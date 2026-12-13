import 'dart:async';

import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:just_audio/just_audio.dart' as ja;

/// O que o player precisa de um tocador de áudio.
/// Separado para que os testes usem um tocador de mentirinha.
abstract class AudioBackend {
  Stream<Duration> get position;
  Stream<Duration> get duration;
  Stream<void> get completed;

  /// Avisa quando o tocador pausa ou volta sozinho: uma ligação, o fone
  /// desconectado, outro app pedindo o som.
  Stream<bool> get playingChanges;

  /// Equalizador, quando o tocador tem um (no Android). null = não tem.
  EqualizerControl? get equalizer;

  Future<void> playFile(String path);
  Future<void> playUrl(String url);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> seek(Duration to);
  Future<void> setVolume(double v);
  Future<void> dispose();
}

/// Uma faixa do equalizador: a frequência do meio (Hz).
class EqBand {
  const EqBand(this.centerHz);
  final double centerHz;
}

/// Equalizador de verdade do aparelho.
abstract class EqualizerControl {
  /// Faixas e limites (dB). Só fica pronto depois da primeira música tocar.
  Future<({List<EqBand> bands, double minDb, double maxDb})> describe();
  Future<void> setEnabled(bool on);
  Future<void> setGain(int band, double db);
}

/// Windows: audioplayers (sem equalizador).
class AudioplayersBackend implements AudioBackend {
  final ap.AudioPlayer _p = ap.AudioPlayer(playerId: 'kawaii');

  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Stream<Duration> get duration => _p.onDurationChanged;
  @override
  Stream<void> get completed => _p.onPlayerComplete;
  @override
  Stream<bool> get playingChanges => _p.onPlayerStateChanged
      .where((s) => s == ap.PlayerState.playing || s == ap.PlayerState.paused)
      .map((s) => s == ap.PlayerState.playing);
  @override
  EqualizerControl? get equalizer => null;

  @override
  Future<void> playFile(String path) => _p.play(ap.DeviceFileSource(path));
  @override
  Future<void> playUrl(String url) => _p.play(ap.UrlSource(url));
  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> resume() => _p.resume();
  @override
  Future<void> stop() => _p.stop();
  @override
  Future<void> seek(Duration to) => _p.seek(to);
  @override
  Future<void> setVolume(double v) => _p.setVolume(v);
  @override
  Future<void> dispose() => _p.dispose();
}

/// Android: just_audio (ExoPlayer), com o equalizador do sistema.
/// O controle da tela de bloqueio e da notificação fica em media_handler.dart.
class JustAudioBackend implements AudioBackend {
  JustAudioBackend() {
    _p = ja.AudioPlayer(
      audioPipeline: ja.AudioPipeline(androidAudioEffects: [_eq]),
    );
  }

  final _eq = ja.AndroidEqualizer();
  late final ja.AudioPlayer _p;

  @override
  Stream<Duration> get position => _p.positionStream;
  @override
  Stream<Duration> get duration =>
      _p.durationStream.where((d) => d != null).cast<Duration>();
  @override
  Stream<void> get completed =>
      _p.processingStateStream.where((s) => s == ja.ProcessingState.completed);
  @override
  Stream<bool> get playingChanges => _p.playingStream.distinct();
  @override
  late final EqualizerControl equalizer = _AndroidEq(_eq);

  // play() só termina quando a música para, então não esperamos por ele.
  @override
  Future<void> playFile(String path) async {
    await _p.setFilePath(path);
    unawaited(_p.play());
  }

  @override
  Future<void> playUrl(String url) async {
    await _p.setUrl(url);
    unawaited(_p.play());
  }

  @override
  Future<void> pause() => _p.pause();
  @override
  Future<void> resume() async => unawaited(_p.play());
  @override
  Future<void> stop() => _p.stop();
  @override
  Future<void> seek(Duration to) => _p.seek(to);
  @override
  Future<void> setVolume(double v) => _p.setVolume(v);
  @override
  Future<void> dispose() => _p.dispose();
}

class _AndroidEq implements EqualizerControl {
  _AndroidEq(this._eq);
  final ja.AndroidEqualizer _eq;

  @override
  Future<({List<EqBand> bands, double minDb, double maxDb})> describe() async {
    final p = await _eq.parameters;
    return (
      bands: [for (final b in p.bands) EqBand(b.centerFrequency)],
      minDb: p.minDecibels,
      maxDb: p.maxDecibels,
    );
  }

  @override
  Future<void> setEnabled(bool on) => _eq.setEnabled(on);

  @override
  Future<void> setGain(int band, double db) async {
    final p = await _eq.parameters;
    if (band < p.bands.length) await p.bands[band].setGain(db);
  }
}
