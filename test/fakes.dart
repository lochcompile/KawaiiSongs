import 'dart:async';

import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/lyrics_service.dart';
import 'package:kawaii_songs/services/audio_backend.dart';
import 'package:kawaii_songs/services/online_music.dart';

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
  Future<void> playUrl(String url) async {
    if (failNext) {
      failNext = false;
      throw Exception('internet caiu');
    }
    played.add(url);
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

/// YouTube Music de mentirinha.
class FakeOnline implements OnlineMusic {
  FakeOnline({this.results = const [], this.delay = Duration.zero});
  List<Song> results;
  Duration delay;
  final List<String> searches = [];
  final List<String> resolved = [];
  bool fail = false;

  @override
  Future<List<Song>> search(String query) async {
    searches.add(query);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return results;
  }

  @override
  Future<String> audioUrl(String videoId) async {
    resolved.add(videoId);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return 'https://audio.example/$videoId.m4a';
  }

  @override
  void dispose() {}
}

/// Fonte de letras de mentirinha.
class FakeLyricsSource implements LyricsSource {
  FakeLyricsSource({this.lyrics, this.fail = false});
  Lyrics? lyrics;
  bool fail;
  final List<String> asked = [];

  @override
  Future<Lyrics?> find(Song song, {Duration? duration}) async {
    asked.add(song.title);
    if (fail) throw Exception('sem internet');
    return lyrics;
  }
}
