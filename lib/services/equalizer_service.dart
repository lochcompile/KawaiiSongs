import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio_backend.dart';

/// Um jeito pronto de equalizar. Os ganhos são pontos (Hz → dB) e cada
/// aparelho pega o valor certo para as faixas que tiver.
class EqPreset {
  const EqPreset(this.id, this.name, this.curve);
  final String id;

  /// Em português (é a chave da tradução).
  final String name;
  final List<(double, double)> curve;

  /// Ganho (dB) numa frequência, ligando os pontos da curva em escala log.
  double gainAt(double hz) {
    if (curve.isEmpty) return 0;
    final x = log(max(hz, 1));
    if (x <= log(curve.first.$1)) return curve.first.$2;
    if (x >= log(curve.last.$1)) return curve.last.$2;
    for (var i = 0; i < curve.length - 1; i++) {
      final (h0, g0) = curve[i];
      final (h1, g1) = curve[i + 1];
      final x0 = log(h0), x1 = log(h1);
      if (x <= x1) return g0 + (g1 - g0) * (x - x0) / (x1 - x0);
    }
    return curve.last.$2;
  }

  static const custom = 'custom';

  static const all = [
    EqPreset('flat', 'Normal', [(60, 0), (14000, 0)]),
    EqPreset('bass', 'Grave fofinho', [
      (60, 6),
      (230, 4),
      (910, 0),
      (3600, 0),
      (14000, 0.5),
    ]),
    EqPreset('vocal', 'Voz clarinha', [
      (60, -2),
      (230, -1),
      (910, 3),
      (3600, 3.5),
      (14000, 1),
    ]),
    EqPreset('pop', 'Pop', [
      (60, -1),
      (230, 2),
      (910, 4),
      (3600, 2),
      (14000, -1),
    ]),
    EqPreset('lofi', 'Lo-fi quentinho', [
      (60, 3),
      (230, 2),
      (910, -1),
      (3600, -2.5),
      (14000, -4),
    ]),
    EqPreset('treble', 'Brilhinho', [
      (60, 0),
      (230, 0),
      (910, 0.5),
      (3600, 3),
      (14000, 5),
    ]),
  ];
}

/// Faixas padrão (as do Android na maioria dos celulares), usadas enquanto o
/// aparelho não diz as dele.
const defaultEqBands = [
  EqBand(60),
  EqBand(230),
  EqBand(910),
  EqBand(3600),
  EqBand(14000),
];

/// Equalizador: liga/desliga, escolhe um jeito pronto ou mexe faixa por faixa.
/// Guarda a escolha no aparelho e aplica no tocador quando ele estiver pronto.
class EqualizerService extends ChangeNotifier {
  EqualizerService(this._prefs, this._control) {
    _load();
    final c = _control;
    if (c != null) unawaited(_connect(c));
  }

  static const _kKey = 'equalizer';
  final SharedPreferences _prefs;
  final EqualizerControl? _control;

  bool _enabled = false;
  String _preset = 'flat';
  List<EqBand> _bands = defaultEqBands;
  double _minDb = -15;
  double _maxDb = 15;
  List<double> _gains = List.filled(defaultEqBands.length, 0);
  bool _ready = false;
  bool _failed = false;

  /// false no Windows (o tocador de lá não tem equalizador) e nos celulares
  /// que não deixam criar um.
  bool get supported => _control != null && !_failed;

  /// O celular não deixou usar o equalizador.
  bool get failed => _failed;
  bool get enabled => _enabled;
  String get preset => _preset;
  List<EqBand> get bands => _bands;
  List<double> get gains => List.unmodifiable(_gains);
  double get minDb => _minDb;
  double get maxDb => _maxDb;

  /// true depois que o aparelho mostrou as faixas dele (na 1ª música).
  bool get ready => _ready;

  Future<void> _connect(EqualizerControl c) async {
    try {
      final d = await c.describe();
      if (d.bands.isEmpty) return;
      _minDb = d.minDb;
      _maxDb = d.maxDb;
      if (d.bands.length != _bands.length) {
        _bands = d.bands;
        _gains = _curveFor(_preset);
      } else {
        _bands = d.bands;
      }
      _clamp();
      _ready = true;
      notifyListeners();
      await _apply();
    } catch (e) {
      debugPrint('KawaiiSongs: equalizador indisponível: $e');
      _failed = true;
      notifyListeners();
    }
  }

  void setEnabled(bool on) {
    if (on == _enabled) return;
    _enabled = on;
    _changed();
  }

  void usePreset(String id) {
    _preset = id;
    _gains = _curveFor(id);
    _clamp();
    _enabled = true;
    _changed();
  }

  /// Mexer numa faixa vira "Do meu jeito".
  void setGain(int band, double db) {
    if (band < 0 || band >= _gains.length) return;
    _gains[band] = db.clamp(_minDb, _maxDb);
    _preset = EqPreset.custom;
    _enabled = true;
    _changed();
  }

  List<double> _curveFor(String id) {
    final p = EqPreset.all.where((p) => p.id == id).firstOrNull;
    if (p == null) return List.of(_gains);
    return [for (final b in _bands) p.gainAt(b.centerHz)];
  }

  void _clamp() {
    _gains = [for (final g in _gains) g.clamp(_minDb, _maxDb).toDouble()];
  }

  void _changed() {
    notifyListeners();
    _save();
    unawaited(_apply());
  }

  Future<void> _apply() async {
    final c = _control;
    if (c == null || !_ready) return;
    try {
      await c.setEnabled(_enabled);
      for (var i = 0; i < _gains.length; i++) {
        await c.setGain(i, _enabled ? _gains[i] : 0);
      }
    } catch (e) {
      debugPrint('KawaiiSongs: equalizador não aplicou: $e');
    }
  }

  void _save() => _prefs.setString(
    _kKey,
    jsonEncode({'on': _enabled, 'preset': _preset, 'gains': _gains}),
  );

  void _load() {
    final raw = _prefs.getString(_kKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _enabled = j['on'] == true;
      _preset = j['preset'] as String? ?? 'flat';
      final g = [
        for (final v in (j['gains'] as List? ?? const []))
          (v as num).toDouble(),
      ];
      if (g.length == _bands.length) {
        _gains = g;
      } else {
        _gains = _curveFor(_preset);
      }
    } catch (_) {
      // Configuração estragada: fica no normal.
    }
  }
}
