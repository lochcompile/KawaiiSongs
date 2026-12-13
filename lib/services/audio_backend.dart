import 'dart:async';

import 'package:flutter/services.dart';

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
  // Sem os efeitos do just_audio: em alguns celulares criar o equalizador
  // dá erro no Android e fecha o app. O nosso (KawaiiEqualizer.kt) trata o erro.
  final _p = ja.AudioPlayer();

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
  late final EqualizerControl equalizer = NativeEqualizer(
    _p.androidAudioSessionIdStream,
  );

  // play() só termina quando a música para, então não esperamos por ele.
  @override
  Future<void> playFile(String path) async {
    await _p.setFilePath(path);
    unawaited(_p.play());
  }

  @override
  Future<void> playUrl(String url) async {
    // Se o áudio não abrir, avisamos em vez de ficar carregando para sempre.
    await _p.setUrl(url).timeout(const Duration(seconds: 25));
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

/// Equalizador do Android (android/.../KawaiiEqualizer.kt), preso à sessão
/// de áudio do tocador. Se o celular não deixar, [describe] dá erro e a tela
/// mostra que não tem equalizador; a música continua tocando.
class NativeEqualizer implements EqualizerControl {
  NativeEqualizer(Stream<int?> sessions, {MethodChannel? channel})
    : _ch = channel ?? const MethodChannel('app.kawaiisongs/equalizer') {
    sessions.where((s) => s != null && s != 0).distinct().listen((s) {
      _session = s;
      final first = _first;
      if (!first.isCompleted) {
        first.complete(s);
      } else {
        // O tocador trocou de sessão: o Kotlin recria e reaplica sozinho.
        unawaited(_attach(s!).then((_) {}, onError: (_) {}));
      }
    });
  }

  final MethodChannel _ch;
  final _first = Completer<int?>();
  int? _session;

  Future<Map<Object?, Object?>> _attach(int session) async => (await _ch
      .invokeMapMethod<Object?, Object?>('attach', {'session': session}))!;

  @override
  Future<({List<EqBand> bands, double minDb, double maxDb})> describe() async {
    final session = _session ?? await _first.future;
    final d = await _attach(session!);
    return (
      bands: [
        for (final hz in (d['bands'] as List? ?? const []))
          EqBand((hz as num).toDouble()),
      ],
      minDb: (d['minDb'] as num).toDouble(),
      maxDb: (d['maxDb'] as num).toDouble(),
    );
  }

  @override
  Future<void> setEnabled(bool on) =>
      _ch.invokeMethod('setEnabled', {'enabled': on});

  @override
  Future<void> setGain(int band, double db) =>
      _ch.invokeMethod('setGain', {'band': band, 'db': db});
}
