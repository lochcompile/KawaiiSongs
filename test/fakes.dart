import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart';
import 'package:http/testing.dart';

import 'package:kawaii_songs/models/lyrics.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/lyrics_service.dart';
import 'package:kawaii_songs/services/audio_backend.dart';
import 'package:kawaii_songs/services/google_account.dart';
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

/// YouTube Music de mentirinha.
class FakeOnline implements OnlineMusic {
  FakeOnline({this.results = const [], this.delay = Duration.zero});
  List<Song> results;
  Duration delay;
  final List<String> searches = [];
  final List<String> resolved = [];
  bool fail = false;

  /// Erro ao pedir o áudio (ex.: o YouTube recusou).
  Exception? audioError;

  @override
  Future<List<Song>> search(String query) async {
    searches.add(query);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return searchFor[query] ?? results;
  }

  @override
  Future<String> audioUrl(String videoId) async {
    resolved.add(videoId);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    if (audioError != null) throw audioError!;
    return 'https://audio.example/$videoId.m4a';
  }

  /// Relacionadas por vídeo (as que não estiverem aqui voltam vazias).
  Map<String, List<Song>> relatedTo = {};

  /// Resultados de busca por termo (senão, [results]).
  Map<String, List<Song>> searchFor = {};
  final List<String> relatedAsked = [];

  @override
  Future<List<Song>> related(String videoId) async {
    relatedAsked.add(videoId);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    return relatedTo[videoId] ?? const [];
  }

  /// Busca do YouTube Music: por termo, ou as [results] como músicas.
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
        MusicFilter.videos => MusicKind.video,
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
  Future<MusicPage> browse(String browseId, {String? playlistId}) async {
    browsed.add(browseId);
    await Future<void>.delayed(delay);
    if (fail) throw Exception('sem internet');
    final page = pages[browseId];
    if (page == null) throw Exception('não existe');
    return page;
  }

  String language = 'pt';

  /// Pares áudio/clipe por videoId.
  Map<String, SongVersions> versionsFor = {};

  @override
  Future<SongVersions?> versions(Song song) async {
    await Future<void>.delayed(delay);
    return versionsFor[song.videoId];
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

/// Login do Google de mentirinha.
class FakeGoogleLogin implements GoogleLogin {
  FakeGoogleLogin({
    this.available = true,
    this.cancel = false,
    this.deny = false,
  });
  @override
  final bool available;
  bool cancel;

  /// Simula o "Acesso bloqueado" do Google (conta fora dos testadores).
  bool deny;
  bool signedIn = false;
  int refreshes = 0;
  Completer<void>? hold;

  @override
  Future<GoogleUser?> restore() async => null;

  @override
  Future<GoogleUser> signIn() async {
    await hold?.future;
    if (cancel) throw LoginCanceled();
    if (deny) throw PermissionDenied('mae@example.com', 'canceled');
    signedIn = true;
    return const GoogleUser(name: 'Mamãe', email: 'mae@example.com');
  }

  @override
  Future<String> accessToken({bool forceRefresh = false}) async {
    if (!signedIn) throw LoginNeeded();
    if (forceRefresh) refreshes++;
    return 'token-$refreshes';
  }

  @override
  Future<void> signOut() async => signedIn = false;
}

/// API do YouTube de mentirinha: um canal com curtidas e duas playlists.
MockClient fakeYouTube({
  List<String>? log,
  bool quota = false,
  bool noChannel = false,
}) => MockClient((req) async {
  log?.add('${req.url.path.split('/').last} ${req.url.query}');
  Response json(Object body, [int status = 200]) => Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
  if (quota) {
    return json({
      'error': {
        'code': 403,
        'errors': [
          {'reason': 'quotaExceeded'},
        ],
      },
    }, 403);
  }
  Map<String, Object> item(String id, String title, String? owner) => {
    'snippet': {
      'title': title,
      'videoOwnerChannelTitle': ?owner,
      'resourceId': {'videoId': id},
      'thumbnails': {
        'default': {'url': 'https://i.ytimg.com/$id.jpg'},
      },
    },
  };
  final q = req.url.queryParameters;
  switch (req.url.path.split('/').last) {
    case 'channels' when noChannel:
      return json({'items': <Object>[]});
    case 'channels':
      return json({
        'items': [
          {
            'snippet': {'title': 'Canal da Mamãe'},
            'contentDetails': {
              'relatedPlaylists': {'likes': 'LL'},
            },
          },
        ],
      });
    case 'playlists':
      return json({
        'items': [
          {
            'id': 'PL1',
            'snippet': {'title': 'Para cozinhar'},
            'contentDetails': {'itemCount': 3},
          },
          {
            'id': 'PL2',
            'snippet': {'title': 'Sertanejo'},
            'contentDetails': {'itemCount': 1},
          },
        ],
      });
    case 'playlistItems':
      return switch (q['playlistId']) {
        'LL' => json({
          'items': [
            item('a1', 'Fofura (Official Video)', 'Banda Fofa - Topic'),
            item('a2', 'Outra Curtida', 'Cantora'),
          ],
        }),
        'PL1' when q['pageToken'] == null => json({
          'nextPageToken': 'p2',
          'items': [
            item('c1', 'Bolo de Cenoura', 'Cozinha Musical'),
            item('xx', 'Deleted video', null),
          ],
        }),
        'PL1' => json({
          'items': [item('c2', 'Café Quentinho', 'Cozinha Musical')],
        }),
        _ => json({
          'items': [item('s1', 'Moda de Viola', 'Dupla')],
        }),
      };
    case 'videos':
      final ids = q['id']!.split(',');
      return json({
        'items': [
          for (final id in ids)
            {
              'id': id,
              'contentDetails': {'duration': 'PT3M5S'},
            },
        ],
      });
  }
  return json({}, 404);
});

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

/// Um app oficial de mentirinha (Spotify / YouTube Music).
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
