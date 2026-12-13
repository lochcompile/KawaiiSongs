import 'dart:async';

import 'package:audioplayers/audioplayers.dart';

/// O que o player precisa de um tocador de áudio.
/// Separado para que os testes usem um tocador de mentirinha.
abstract class AudioBackend {
  Stream<Duration> get position;
  Stream<Duration> get duration;
  Stream<void> get completed;

  Future<void> playFile(String path);
  Future<void> playUrl(String url);
  Future<void> pause();
  Future<void> resume();
  Future<void> stop();
  Future<void> seek(Duration to);
  Future<void> setVolume(double v);
  Future<void> dispose();
}

class AudioplayersBackend implements AudioBackend {
  final AudioPlayer _p = AudioPlayer(playerId: 'kawaii');

  @override
  Stream<Duration> get position => _p.onPositionChanged;
  @override
  Stream<Duration> get duration => _p.onDurationChanged;
  @override
  Stream<void> get completed => _p.onPlayerComplete;

  @override
  Future<void> playFile(String path) => _p.play(DeviceFileSource(path));
  @override
  Future<void> playUrl(String url) => _p.play(UrlSource(url));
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
