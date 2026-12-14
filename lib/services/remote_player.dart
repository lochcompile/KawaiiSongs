import 'dart:async';

import 'package:flutter/foundation.dart' show protected;

import '../l10n/l10n.dart';
import '../models/song.dart';

/// O que o outro app (Spotify) está tocando agora.
class RemoteState {
  const RemoteState({
    required this.key,
    required this.playing,
    required this.position,
    required this.duration,
  });

  /// Identifica a faixa lá dentro (o endereço do Spotify, ou nome + artista).
  final String? key;
  final bool playing;
  final Duration position;
  final Duration duration;
}

/// O andamento da NOSSA música no outro app.
class RemotePlayback {
  const RemotePlayback({
    required this.playing,
    required this.position,
    required this.duration,
    this.ended = false,
  });
  final bool playing;
  final Duration position;
  final Duration duration;

  /// A música acabou (ou o outro app passou para outra): hora da próxima.
  final bool ended;
}

/// O outro app não tocou. [message] é para a pessoa; [detail], o motivo técnico.
class RemoteUnavailable implements Exception {
  RemoteUnavailable(this.message, [this.detail]);
  final Msg message;
  final String? detail;
  @override
  String toString() => '${message.toString()} ${detail ?? ''}'.trim();
}

/// Um app oficial que toca as músicas online por nós (com a conta Premium da
/// pessoa, sem anúncios). A fila, o aleatório, o repetir, a letra e o
/// histórico continuam no KawaiiSongs: ele só manda tocar e acompanha.
abstract class RemotePlayer {
  /// "Spotify".
  String get name;

  /// Começa [song] no outro app. Lança [RemoteUnavailable] se não der.
  Future<void> play(Song song);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration to);

  /// Como vai a música que mandamos tocar (e quando ela acaba).
  Stream<RemotePlayback> get playback;

  void dispose();
}

/// A parte comum: olha o que o outro app conta ([states]) e descobre se ainda
/// é a nossa música, até onde foi e quando ela acabou.
abstract class TrackingRemote implements RemotePlayer {
  TrackingRemote({
    DateTime Function()? clock,
    this.tickEvery = const Duration(milliseconds: 250),
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// A hora agora (o relógio dos testes, quando há).
  @protected
  DateTime now() => _clock();

  /// O Spotify só conta a posição quando algo muda (pausa, pulo...). Entre
  /// uma notícia e outra, contamos o tempo nós mesmos, nesse ritmo, para a
  /// letra andar junto.
  final Duration tickEvery;
  Timer? _tick;
  DateTime? _lastAt;
  final _out = StreamController<RemotePlayback>.broadcast();
  StreamSubscription<RemoteState>? _sub;

  /// A faixa que é nossa (descoberta depois de mandar tocar).
  String? _ours;

  /// A faixa que esperamos ver (quando o app diz qual vai tocar).
  String? _expected;
  String? _before;
  DateTime? _askedAt;
  bool _endedSent = false;
  RemoteState? _last;

  /// O que o outro app está tocando, sempre que mudar (ou de tempos em tempos).
  Stream<RemoteState> get states;

  @override
  Stream<RemotePlayback> get playback => _out.stream;

  /// Chame logo antes de mandar o outro app tocar. [expectedKey]: a faixa
  /// que vai tocar, se souber (o Spotify sabe).
  void startTracking({String? expectedKey}) {
    _sub ??= states.listen(_onState);
    _expected = expectedKey;
    _before = _last?.key;
    _ours = null;
    _askedAt = _clock();
    _endedSent = false;
  }

  void stopTracking() {
    _stopTick();
    _ours = null;
    _expected = null;
    _askedAt = null;
  }

  void _onState(RemoteState s) {
    _last = s;
    _lastAt = _clock();
    final asked = _askedAt;
    if (asked == null || s.key == null) return;
    if (_ours == null) {
      final waited = _clock().difference(asked);
      final isOurs = _expected != null
          ? s.key == _expected
          : (s.key != _before ||
                (waited > const Duration(seconds: 2) &&
                    s.position < const Duration(seconds: 3)));
      if (!isOurs) return;
      _ours = s.key;
    }
    if (_endedSent) return;
    final nearEnd =
        s.duration > Duration.zero &&
        s.position >= s.duration - const Duration(seconds: 2);
    // Logo depois de mandar tocar, o app ainda pode contar o fim da anterior.
    if (nearEnd && _clock().difference(asked) < const Duration(seconds: 2)) {
      return;
    }
    if (s.key != _ours || (!s.playing && nearEnd)) {
      // Passou para outra faixa (o outro app seguiu sozinho) ou parou no fim.
      _endedSent = true;
      _stopTick();
      _out.add(
        RemotePlayback(
          playing: false,
          position: s.duration,
          duration: s.duration,
          ended: true,
        ),
      );
      return;
    }
    _out.add(
      RemotePlayback(
        playing: s.playing,
        position: s.position,
        duration: s.duration,
      ),
    );
    if (s.playing) {
      _tick ??= Timer.periodic(tickEvery, (_) => _onTick());
    } else {
      _stopTick();
    }
  }

  void _onTick() {
    final s = _last;
    final at = _lastAt;
    if (s == null ||
        at == null ||
        _ours == null ||
        s.key != _ours ||
        _endedSent ||
        !s.playing) {
      _stopTick();
      return;
    }
    var pos = s.position + _clock().difference(at);
    if (s.duration > Duration.zero && pos > s.duration) pos = s.duration;
    _out.add(
      RemotePlayback(playing: true, position: pos, duration: s.duration),
    );
  }

  void _stopTick() {
    _tick?.cancel();
    _tick = null;
  }

  @override
  void dispose() {
    _stopTick();
    _sub?.cancel();
    _out.close();
  }
}
