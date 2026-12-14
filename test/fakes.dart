import 'dart:async';

import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/lyrics_service.dart';
import 'package:kawaii_songs/services/audio_backend.dart';
import 'package:kawaii_songs/services/online_music.dart';
import 'package:kawaii_songs/services/remote_player.dart';

/// Tocador de mentirinha para testes (não toca som de verdade).
class FakeAudio implements AudioBackend {
  final _pos = StreamController<Duration>.broadcast();
  final _dur = StreamController<Duration>.broadcast();
  final _done = StreamController<void>.broadcast();
  final _playingCtl = StreamController<bool>.broadcast();

  /// Equalizador de mentirinha (null = como no Windows).
  FakeEqualizer? eq;

  /// Simula o sistema pausando/voltando (ligação, fone desconectado).
  void systemSetPlaying(bool on) => _playingCtl.add(on);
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
  Stream<bool> get playingChanges => _playingCtl.stream;
  @override
  EqualizerControl? get equalizer => eq;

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

/// Catálogo (Spotify) de mentirinha.
class FakeOnline implements OnlineMusic {
  FakeOnline({this.results = const [], this.delay = Duration.zero});
  List<Song> results;
  Duration delay;
  final List<String> searches = [];
  bool fail = false;

  @override
  Future<List<Song>> search(String query) async {
    searches.add(query);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return searchFor[query] ?? results;
  }

  /// Relacionadas por vídeo (as que não estiverem aqui voltam vazias).
  Map<String, List<Song>> relatedTo = {};

  /// Resultados de busca por termo (senão, [results]).
  Map<String, List<Song>> searchFor = {};
  final List<String> relatedAsked = [];

  /// Segura a resposta das parecidas até completar (internet lenta).
  Completer<void>? relatedGate;

  @override
  Future<List<Song>> related(String videoId) async {
    relatedAsked.add(videoId);
    await Future<void>.delayed(delay);
    await relatedGate?.future;
    if (fail) throw Exception('sem internet');
    return relatedTo[videoId] ?? const [];
  }

  /// Busca completa: por termo, ou as [results] como músicas.
  Map<String, MusicSearch> musicFor = {};
  final List<(String, MusicFilter?)> musicSearches = [];

  @override
  Future<MusicSearch> searchMusic(String query, {MusicFilter? filter}) async {
    musicSearches.add((query, filter));
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    final found = musicFor[query];
    if (found != null) {
      if (filter == null) return found;
      final kind = switch (filter) {
        MusicFilter.songs => MusicKind.song,
        MusicFilter.albums => MusicKind.album,
        MusicFilter.artists => MusicKind.artist,
        MusicFilter.playlists => MusicKind.playlist,
      };
      return MusicSearch(
        sections: [
          MusicSection('', [
            for (final i in found.items)
              if (i.kind == kind) i,
          ]),
        ],
      );
    }
    final songs = searchFor[query] ?? results;
    return MusicSearch(
      sections: [
        MusicSection('Músicas', [
          for (final s in songs)
            MusicItem(
              kind: MusicKind.song,
              title: s.title,
              subtitle: s.artist,
              song: s,
            ),
        ]),
      ],
    );
  }

  /// Páginas de álbum/artista/playlist.
  Map<String, MusicPage> pages = {};
  final List<String> browsed = [];

  @override
  Future<MusicPage> browse(String browseId) async {
    browsed.add(browseId);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    final page = pages[browseId];
    if (page == null) throw Exception('não existe');
    return page;
  }

  /// Páginas de artista (endereço → página).
  Map<String, ArtistPage> artistPages = {};

  /// Mais lançamentos: (endereço, grupo) → próxima página.
  Map<(String, ReleaseGroup), List<Release>> moreReleases = {};
  final List<(String, ReleaseGroup, int)> releasesAsked = [];

  @override
  Future<ArtistPage> artist(String uri) async {
    browsed.add(uri);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    final page = artistPages[uri];
    if (page == null) throw Exception('não existe');
    return page;
  }

  @override
  Future<(List<Release>, bool)> releases(
    String uri,
    ReleaseGroup group, {
    int offset = 0,
  }) async {
    releasesAsked.add((uri, group, offset));
    return (moreReleases[(uri, group)] ?? const <Release>[], false);
  }

  /// Artistas pelo nome → endereço da página.
  Map<String, String> artists = {};
  final List<String> artistsAsked = [];

  @override
  Future<String?> findArtist(String name) async {
    artistsAsked.add(name);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return artists[name];
  }

  /// O álbum de cada música (pelo id do Spotify).
  Map<String, MusicItem> albums = {};
  final List<String> albumsAsked = [];

  @override
  Future<MusicItem?> albumOf(String songId) async {
    albumsAsked.add(songId);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return albums[songId];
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

class FakeEqualizer implements EqualizerControl {
  final ready = Completer<void>();
  bool enabled = false;
  final Map<int, double> gains = {};
  final List<EqBand> bands;
  FakeEqualizer([
    this.bands = const [
      EqBand(60),
      EqBand(230),
      EqBand(910),
      EqBand(3600),
      EqBand(14000),
    ],
  ]);

  @override
  Future<({List<EqBand> bands, double minDb, double maxDb})> describe() async {
    await ready.future;
    return (bands: bands, minDb: -15.0, maxDb: 15.0);
  }

  @override
  Future<void> setEnabled(bool on) async => enabled = on;

  @override
  Future<void> setGain(int band, double db) async => gains[band] = db;
}

/// Um app do Spotify de mentirinha.
class FakeRemote implements RemotePlayer {
  FakeRemote([this.name = 'Spotify']);
  @override
  final String name;
  final List<String> played = [];
  final List<String> log = [];
  RemoteUnavailable? failWith;
  final _ctl = StreamController<RemotePlayback>.broadcast();

  void emit(RemotePlayback p) => _ctl.add(p);

  @override
  Stream<RemotePlayback> get playback => _ctl.stream;

  @override
  Future<void> play(Song song) async {
    if (failWith != null) throw failWith!;
    played.add(song.videoId ?? song.path);
  }

  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> resume() async => log.add('resume');
  @override
  Future<void> seek(Duration to) async => log.add('seek ${to.inSeconds}');
  @override
  void dispose() => _ctl.close();
}
