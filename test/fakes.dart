import 'dart:async';

import 'package:kawaii_songs/services/audio_backend.dart';

/// Tocador de mentirinha para testes (não toca som de verdade).
class FakeAudio implements AudioBackend {
  final _pos = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration>.broadcast();
  final _done = StreamController<void>.broadcast();
  final List<String> played = [];
  bool paused = false;
  bool failNext = false;

  void finishSong() => _done.add(null);
  void emitDuration(Duration d) => _dur.add(d);
  void emitPosition(Duration d) => _pos.add(d);

  @override
  Stream<Duration> get position => _pos.stream;
  @override
  Stream<Duration> get duration => _dur.stream;
  @override
  Stream<void> get completed => _done.stream;

  @override
  Future<void> playFile(String path) async {
    if (failNext) {
      failNext = false;
      throw Exception('arquivo sumiu');
    }
    played.add(path);
    paused = false;
  }

  @override
  Future<void> pause() async => paused = true;
  @override
  Future<void> resume() async => paused = false;
  @override
  Future<void> stop() async {}
  @override
  Future<void> seek(Duration to) async {}
  @override
  Future<void> setVolume(double v) async {}
  @override
  Future<void> dispose() async {}
}
