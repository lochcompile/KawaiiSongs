import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show MissingPluginException;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/player_service.dart';
import 'package:kawaii_songs/services/remote_player.dart';
import 'package:kawaii_songs/services/app_log.dart';
import 'package:kawaii_songs/services/online_music.dart';
import 'package:kawaii_songs/services/spotify_catalog.dart';
import 'package:kawaii_songs/services/spotify_remote.dart';
import 'package:kawaii_songs/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

/// Relógio que a gente avança na mão.
class Clock {
  DateTime now = DateTime(2026, 12, 13, 20);
  DateTime call() => now;
  void tick(int seconds) => now = now.add(Duration(seconds: seconds));
}

class Tracked extends TrackingRemote {
  // Sem o contador de tempo, a não ser no teste dele.
  Tracked(Clock clock, {Duration tick = const Duration(hours: 1)})
    : super(clock: clock.call, tickEvery: tick);
  final ctl = StreamController<RemoteState>.broadcast();
  @override
  Stream<RemoteState> get states => ctl.stream;
  @override
  String get name => 'Teste';
  @override
  Future<void> play(Song song) async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> resume() async {}
  @override
  Future<void> seek(Duration to) async => noteSeek();
  int repeatingSeen = 0;
  @override
  void onRemoteRepeating() => repeatingSeen++;
}

RemoteState st(
  String? key,
  int pos, {
  int dur = 200,
  bool playing = true,
  bool repeating = false,
}) => RemoteState(
  key: key,
  playing: playing,
  position: Duration(seconds: pos),
  duration: Duration(seconds: dur),
  repeating: repeating,
);

class FakeBridge implements SpotifyBridge {
  @override
  String get redirectUrl => spotifyRedirectUrl;
  bool installed = true;
  bool connectFails = false;
  final List<String> log = [];
  final ctl = StreamController<RemoteState>.broadcast();
  int tokens = 0;

  @override
  Future<bool> isInstalled() async => installed;
  @override
  Future<void> connect(String clientId) async {
    log.add('connect $clientId');
    if (connectFails) throw Exception('AUTHENTICATION_SERVICE_UNAVAILABLE');
  }

  /// O que o login (PKCE) devolve; sem nada, uma chave simples.
  SpotifyGrant Function()? grant;
  int logins = 0;

  @override
  Future<SpotifyGrant> authorize(String clientId) async {
    logins++;
    await Future<void>.delayed(Duration.zero);
    return grant?.call() ??
        SpotifyGrant(accessToken: 'tok${++tokens}', expiresIn: 3600);
  }

  @override
  Future<String> token(String clientId) async => 'tok${++tokens}';

  /// Quantos pedidos de tocar o Spotify vai "perder" (aceita e não toca).
  int dropPlays = 0;

  /// Chamado quando a gente pede para tocar.
  void Function()? onPlay;

  @override
  Future<void> play(String uri) async {
    log.add('play $uri');
    onPlay?.call();
    if (dropPlays > 0) {
      dropPlays--;
      return;
    }
    // O Spotify conta que começou.
    ctl.add(
      RemoteState(
        key: uri,
        playing: true,
        position: Duration.zero,
        duration: const Duration(minutes: 3),
      ),
    );
  }

  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> resume() async => log.add('resume');
  @override
  Future<void> seek(Duration to) async => log.add('seek');
  @override
  Future<void> repeatOff() async => log.add('repeat off');
  @override
  Stream<RemoteState> states() => ctl.stream;
}

Map<String, Object> searchJson(List<(String, String, String)> tracks) => {
  'tracks': {
    'items': [
      for (final (uri, name, artist) in tracks)
        {
          'uri': uri,
          'name': name,
          'artists': [
            {'name': artist},
          ],
        },
    ],
  },
};

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('acompanhar o outro app', () {
    late Clock clock;
    late Tracked r;
    late List<RemotePlayback> out;

    setUp(() {
      clock = Clock();
      r = Tracked(clock);
      out = [];
      r.playback.listen(out.add);
    });

    test('sabendo a faixa: ignora a anterior e avisa o fim uma vez', () async {
      r.startTracking(expectedKey: 'nova');
      r.ctl.add(st('velha', 190));
      clock.tick(1);
      r.ctl.add(st('nova', 0));
      clock.tick(5);
      r.ctl.add(st('nova', 5));
      clock.tick(200);
      r.ctl.add(st('outra', 0)); // o app seguiu sozinho
      r.ctl.add(st('outra', 1));
      await settle();
      expect(out.map((p) => (p.position.inSeconds, p.ended)), [
        (0, false),
        (5, false),
        (200, true),
      ]);
    });

    test('sem saber a faixa: a primeira que muda é a nossa', () async {
      r.ctl.add(st('anterior', 100));
      await settle();
      r.startTracking();
      r.ctl.add(st('anterior', 101)); // ainda a de antes
      clock.tick(1);
      r.ctl.add(st('nossa', 0));
      clock.tick(197);
      r.ctl.add(st('nossa', 199, playing: false)); // parou no fim
      await settle();
      expect(out.map((p) => p.ended), [false, true]);
    });

    test('o "repetir" do Spotify recomeçou a mesma: conta como fim', () async {
      r.startTracking(expectedKey: 'nossa');
      r.ctl.add(st('nossa', 0, repeating: true));
      await settle();
      expect(r.repeatingSeen, 1);
      // Nenhuma notícia até o fim; aí ela volta pro começo sozinha.
      clock.tick(201);
      r.ctl.add(st('nossa', 1, repeating: true));
      r.ctl.add(st('nossa', 2, repeating: true));
      await settle();
      expect(out.map((p) => p.ended), [false, true]);
    });

    test('parou no começo depois de acabar: conta como fim', () async {
      r.startTracking(expectedKey: 'nossa');
      r.ctl.add(st('nossa', 0));
      await settle();
      clock.tick(199);
      r.ctl.add(st('nossa', 0, playing: false));
      await settle();
      expect(out.map((p) => p.ended), [false, true]);
    });

    test('voltar pro começo de propósito não pula a música', () async {
      r.startTracking(expectedKey: 'nossa');
      r.ctl.add(st('nossa', 0));
      await settle();
      clock.tick(198);
      await r.seek(Duration.zero);
      r.ctl.add(st('nossa', 0));
      await settle();
      expect(out.map((p) => p.ended), [false, false]);
      // No meio da música, voltar também não é o fim.
      clock.tick(60);
      r.ctl.add(st('nossa', 2));
      await settle();
      expect(out.last.ended, isFalse);
    });

    test(
      'entre as notícias do Spotify, o tempo anda sozinho (letra)',
      () async {
        final fast = Tracked(clock, tick: const Duration(milliseconds: 10));
        final seen = <RemotePlayback>[];
        fast.playback.listen(seen.add);
        fast.startTracking(expectedKey: 'nossa');
        fast.ctl.add(st('nossa', 40));
        await settle();
        clock.tick(3);
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(seen.last.position, const Duration(seconds: 43));
        expect(seen.last.playing, isTrue);
        // Pausou: para de contar.
        fast.ctl.add(st('nossa', 44, playing: false));
        await settle();
        final count = seen.length;
        clock.tick(5);
        await Future<void>.delayed(const Duration(milliseconds: 40));
        expect(seen.length, count);
        expect(seen.last.position, const Duration(seconds: 44));
        fast.dispose();
      },
    );
  });

  group('Spotify', () {
    late FakeBridge bridge;
    late List<http.Request> sent;
    late Object reply;
    var clientId = 'cid';

    SpotifyRemote make({int status = 200}) => SpotifyRemote(
      startTimeout: const Duration(milliseconds: 50),
      clientId: () => clientId,
      bridge: bridge,
      client: MockClient((req) async {
        sent.add(req);
        if (req.headers['Authorization'] == 'Bearer tok1' && status == 401) {
          return http.Response('', 401);
        }
        return http.Response.bytes(utf8.encode(jsonEncode(reply)), 200);
      }),
    );

    final song = Song.online(
      videoId: 'yt1',
      title: 'Blank Space',
      artist: 'Taylor Swift',
    );

    setUp(() {
      bridge = FakeBridge();
      sent = [];
      clientId = 'cid';
      reply = searchJson([
        ('spotify:track:cover', 'Blank Space', 'Cover Band'),
        ('spotify:track:real', 'Blank Space', 'Taylor Swift'),
      ]);
    });

    test('acha a mesma música e manda o Spotify tocar', () async {
      final r = make();
      await r.play(song);
      expect(bridge.log, ['connect cid', 'play spotify:track:real']);
      final q = sent.single.url.queryParameters['q'];
      expect(q, 'track:"Blank Space" artist:"Taylor Swift"');
      expect(sent.single.headers['Authorization'], 'Bearer tok1');
      // Da segunda vez já sabe o endereço (não busca de novo).
      await r.play(song);
      expect(sent, hasLength(1));
    });

    test(
      'o Spotify abriu por cima do app: o app volta para a frente',
      () async {
        for (final (startsInFront, expected) in [(true, 1), (false, 0)]) {
          var front = startsInFront;
          var pulled = 0;
          final r = SpotifyRemote(
            startTimeout: const Duration(milliseconds: 50),
            clientId: () => 'cid',
            bridge: bridge,
            client: MockClient(
              (req) async =>
                  http.Response.bytes(utf8.encode(jsonEncode(reply)), 200),
            ),
            inFront: () => front,
            toFront: () async {
              pulled++;
              front = true;
            },
          );
          // A tela do Spotify aparece quando a gente pede para tocar.
          bridge.onPlay = () => front = false;
          await r.play(song);
          await Future<void>.delayed(const Duration(milliseconds: 1400));
          // Só puxa de volta se o app estava na frente quando a pessoa tocou.
          expect(pulled, expected);
        }
      },
    );

    test('o "repetir" ligado no Spotify é desligado (uma vez)', () async {
      reply = searchJson([
        ('spotify:track:real', 'Blank Space', 'Taylor Swift'),
      ]);
      final r = make();
      await r.play(song);
      bridge.ctl.add(
        const RemoteState(
          key: 'spotify:track:real',
          playing: true,
          position: Duration.zero,
          duration: Duration(minutes: 3),
          repeating: true,
        ),
      );
      bridge.ctl.add(
        const RemoteState(
          key: 'spotify:track:real',
          playing: true,
          position: Duration(seconds: 1),
          duration: Duration(minutes: 3),
          repeating: true,
        ),
      );
      await settle();
      expect(bridge.log.where((l) => l == 'repeat off'), hasLength(1));
    });

    test('o Spotify aceitou e não tocou: reconecta e pede de novo', () async {
      reply = searchJson([
        ('spotify:track:real', 'Blank Space', 'Taylor Swift'),
      ]);
      bridge.dropPlays = 1;
      final r = make();
      await r.play(song);
      expect(bridge.log, [
        'connect cid',
        'play spotify:track:real',
        'connect cid',
        'play spotify:track:real',
      ]);
    });

    test('escolheu outra enquanto esperava: a antiga não insiste', () async {
      reply = searchJson([
        ('spotify:track:real', 'Blank Space', 'Taylor Swift'),
      ]);
      bridge.dropPlays = 1;
      final r = make();
      final first = r.play(song);
      while (!bridge.log.contains('play spotify:track:real')) {
        await settle();
      }
      await r.play(
        Song.online(
          videoId: 'spotify:track:outra',
          title: 'Outra',
          artist: 'X',
        ),
      );
      await first;
      expect(bridge.log.where((l) => l.startsWith('play')), [
        'play spotify:track:real',
        'play spotify:track:outra',
      ]);
    });

    test('a chave (token) venceu: pede outra e tenta de novo', () async {
      final r = make(status: 401);
      await r.play(song);
      expect(sent.map((r) => r.headers['Authorization']), [
        'Bearer tok1',
        'Bearer tok2',
      ]);
      expect(bridge.log.last, 'play spotify:track:real');
    });

    test('sem Client ID, sem o app ou sem conexão: explica', () async {
      clientId = '';
      await expectLater(
        make().play(song),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.message.key,
            'message',
            contains('Client ID'),
          ),
        ),
      );
      clientId = 'cid';
      bridge.installed = false;
      await expectLater(
        make().play(song),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.message.key,
            'message',
            contains('não está instalado'),
          ),
        ),
      );
      bridge
        ..installed = true
        ..connectFails = true;
      await expectLater(
        make().play(song),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.detail,
            'detail',
            contains('AUTHENTICATION'),
          ),
        ),
      );
    });

    test('não achou no Spotify', () async {
      reply = searchJson([]);
      await expectLater(
        make().play(song),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.message,
            'message',
            const Msg('Não achei "{title}" no Spotify.', {
              'title': 'Blank Space',
            }),
          ),
        ),
      );
      expect(sent, hasLength(2)); // tentou a busca exata e a solta
    });

    test('escolhe pelo nome e artista', () {
      final items = parseSpotifyTracks(
        searchJson([
          ('a', 'Anti-Hero - Live', 'Taylor Swift'),
          ('b', 'Anti-Hero', 'Taylor Swift'),
        ]),
      );
      expect(
        pickSpotifyTrack(
          items,
          Song.online(videoId: 'x', title: 'Anti-Hero', artist: 'Taylor Swift'),
        ),
        'b',
      );
      expect(pickSpotifyTrack(const [], song), isNull);
      // Outra música do mesmo artista, ou o mesmo nome de outro artista: não
      // toca uma qualquer.
      final others = parseSpotifyTracks(
        searchJson([
          ('c', 'Style', 'Taylor Swift'),
          ('d', 'Anti-Hero', 'Outra Banda'),
        ]),
      );
      expect(
        pickSpotifyTrack(
          others,
          Song.online(videoId: 'x', title: 'Anti-Hero', artist: 'Taylor Swift'),
        ),
        isNull,
      );
    });
  });

  group('player tocando pelo app oficial', () {
    late FakeAudio audio;
    late FakeRemote remote;
    late PlayerService player;
    final started = <Song>[];
    final a = Song.online(videoId: 'a', title: 'A', artist: 'X');
    final b = Song.online(videoId: 'b', title: 'B', artist: 'X');

    setUp(() {
      audio = FakeAudio();
      remote = FakeRemote();
      started.clear();
      player = PlayerService(
        audio,
        online: FakeOnline(),
        onSongStarted: started.add,
      )..remote = remote;
    });

    test(
      'a música online toca no app e a fila segue pelo KawaiiSongs',
      () async {
        await player.playQueue([a, b]);
        expect(remote.played, ['a']);
        expect(audio.played, isEmpty); // nada tocado direto
        expect(player.playingVia, 'Spotify');
        expect(player.isLoading, isFalse);
        expect(started, [a]);

        remote.emit(
          const RemotePlayback(
            playing: true,
            position: Duration(seconds: 30),
            duration: Duration(minutes: 3),
          ),
        );
        await settle();
        expect(player.position, const Duration(seconds: 30));
        expect(player.duration, const Duration(minutes: 3));

        await player.togglePlay();
        expect(remote.log, ['pause']);
        await player.seek(const Duration(seconds: 10));
        expect(remote.log.last, 'seek 10');

        // Acabou lá: o KawaiiSongs manda a próxima da fila.
        remote.emit(
          const RemotePlayback(
            playing: false,
            position: Duration.zero,
            duration: Duration.zero,
            ended: true,
          ),
        );
        await settle();
        await settle();
        expect(remote.played, ['a', 'b']);
        expect(player.current, b);
      },
    );

    test('música do celular toca direto e pausa o app oficial', () async {
      await player.playQueue([a]);
      await player.playQueue([Song.fromPath('/m/Artista - Local.mp3')]);
      expect(remote.log, ['pause']);
      expect(audio.played, ['/m/Artista - Local.mp3']);
      expect(player.playingVia, isNull);
    });

    test('o app oficial não tocou: aviso e o motivo', () async {
      remote.failWith = RemoteUnavailable(
        const Msg('O app do Spotify não está instalado neste celular.'),
        'detalhe',
      );
      await player.playQueue([a]);
      expect(player.isPlaying, isFalse);
      expect(player.lastError.toString(), contains('não está instalado'));
      expect(player.errorDetail, 'detalhe');
    });
  });

  group('Spotify: login e busca', () {
    late FakeBridge bridge;
    late List<Uri> asked;
    late Map<String, Object> replies;

    SpotifyRemote make() => SpotifyRemote(
      startTimeout: const Duration(milliseconds: 50),
      clientId: () => 'cid',
      bridge: bridge,
      client: MockClient((req) async {
        asked.add(req.url);
        final r = replies[req.url.path];
        if (r == null) return http.Response('{"error":"nope"}', 403);
        return http.Response.bytes(utf8.encode(jsonEncode(r)), 200);
      }),
    );

    Map<String, Object> track(String id, String name) => {
      'uri': 'spotify:track:$id',
      'popularity': id == 'style' ? 80 : 60,
      'name': name,
      'duration_ms': 231000,
      'artists': [
        {'name': 'Taylor Swift'},
      ],
      'album': {
        'name': '1989',
        'images': [
          {'url': 'https://i.scdn.co/image/$id'},
        ],
      },
    };

    setUp(() {
      bridge = FakeBridge();
      asked = [];
      replies = {
        '/v1/me': {'display_name': 'Irmã', 'id': 'irma', 'product': 'premium'},
        '/v1/search': {
          'tracks': {
            'items': [track('blank', 'Blank Space'), track('style', 'Style')],
          },
          'artists': {
            'items': [
              {
                'uri': 'spotify:artist:ts',
                'name': 'Taylor Swift',
                'images': [
                  {'url': 'https://i.scdn.co/image/ts'},
                ],
              },
            ],
          },
          'albums': {
            'items': [
              {
                'uri': 'spotify:album:1989',
                'name': '1989',
                'release_date': '2014-10-27',
                'artists': [
                  {'name': 'Taylor Swift'},
                ],
                'images': const [],
              },
            ],
          },
          'playlists': {
            'items': [
              null, // o Spotify às vezes manda vazio
              {
                'uri': 'spotify:playlist:pl',
                'name': 'Swiftie',
                'owner': {'display_name': 'Irmã'},
              },
            ],
          },
        },
        '/v1/albums/1989': {
          'name': '1989',
          'release_date': '2014',
          'artists': [
            {'name': 'Taylor Swift'},
          ],
          'images': [
            {'url': 'https://i.scdn.co/image/1989'},
          ],
          'tracks': {
            'items': [
              {
                'uri': 'spotify:track:blank',
                'name': 'Blank Space',
                'duration_ms': 231000,
                'artists': [
                  {'name': 'Taylor Swift'},
                ],
              },
            ],
          },
        },
        '/v1/playlists/pl': {
          'name': 'Swiftie',
          'owner': {'display_name': 'Irmã'},
          'items': {
            'items': [
              {'item': track('style', 'Style')},
            ],
          },
        },
      };
    });

    test('entrar mostra o nome da conta', () async {
      final r = make();
      expect(await r.login(), 'Irmã');
      expect(r.accountName, 'Irmã');
      expect(r.loggedIn, isTrue);
      expect(r.accountProduct, 'premium');
      expect(r.isFree, isFalse);
      expect(appLog.text, contains('entrou: Irmã, conta premium'));
    });

    test('conta Grátis é avisada', () async {
      replies['/v1/me'] = {'display_name': 'Eu', 'product': 'free'};
      final r = make();
      await r.login();
      expect(r.isFree, isTrue);
    });

    test('entrar com o cadastro errado mostra o motivo', () async {
      replies.remove('/v1/me');
      await expectLater(
        make().login(),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.detail,
            'detail',
            contains('/v1/me 403'),
          ),
        ),
      );
    });

    test(
      'busca do Spotify vira prateleiras e as músicas tocam direto',
      () async {
        final r = make();
        final res = await SpotifyCatalog(r).searchMusic('taylor swift');
        expect(res.top!.kind, MusicKind.artist);
        expect(res.sections.map((s) => s.items.first.kind), [
          MusicKind.song,
          MusicKind.artist,
          MusicKind.album,
          MusicKind.playlist,
        ]);
        final song = res.sections.first.items.first;
        expect(song.subtitle, 'Taylor Swift • 1989');
        expect(song.song!.videoId, 'spotify:track:blank');
        expect(song.song!.duration, const Duration(seconds: 231));
        expect(res.sections[2].items.single.subtitle, 'Taylor Swift • 2014');
        // Já é do Spotify: toca sem buscar de novo.
        asked.clear();
        await r.play(song.song!);
        expect(bridge.log.last, 'play spotify:track:blank');
        expect(asked.where((u) => u.path == '/v1/search'), isEmpty);
      },
    );

    test('álbum e playlist do Spotify', () async {
      final c = SpotifyCatalog(make());
      final album = await c.browse('spotify:album:1989');
      expect(album.title, '1989');
      expect(album.songs.single.thumbnail, 'https://i.scdn.co/image/1989');
      final pl = await c.browse('spotify:playlist:pl');
      expect(pl.songs.single.title, 'Style');
    });

    test(
      'o álbum de uma música (e guarda para não perguntar de novo)',
      () async {
        final c = SpotifyCatalog(make());
        replies['/v1/tracks/blank'] = {
          ...track('blank', 'Blank Space'),
          'album': {
            'uri': 'spotify:album:1989',
            'name': '1989',
            'album_type': 'album',
            'release_date': '2014-10-27',
            'artists': [
              {'name': 'Taylor Swift'},
            ],
          },
        };
        final album = await c.albumOf('spotify:track:blank');
        expect(album?.browseId, 'spotify:album:1989');
        expect(album?.title, '1989');
        expect(album?.subtitle, 'Taylor Swift • 2014');
        asked.clear();
        await c.albumOf('spotify:track:blank');
        expect(asked, isEmpty);
        // Sem álbum na resposta: null.
        replies['/v1/tracks/solta'] = {'name': 'Solta'};
        expect(await c.albumOf('spotify:track:solta'), isNull);
      },
    );

    test('artista pelo nome, página dele e parecidas (Descobrir)', () async {
      final c = SpotifyCatalog(make());
      expect(
        await c.findArtist('Taylor Swift, Ed Sheeran'),
        'spotify:artist:ts',
      );
      expect(await c.findArtist(Song.unknownArtist), isNull);

      // Sem "top-tracks" (apps novos do Spotify): as músicas vêm da busca.
      replies['/v1/artists/ts'] = {'name': 'Taylor Swift'};
      final page = await c.browse('spotify:artist:ts');
      expect(page.title, 'Taylor Swift');
      expect(page.songs.map((s) => s.title), ['Style', 'Blank Space']);
      expect(
        asked.where((u) => u.path == '/v1/search').last.queryParameters['q'],
        'artist:"Taylor Swift"',
      );

      replies['/v1/tracks/blank'] = track('blank', 'Blank Space');
      final related = await c.related('spotify:track:blank');
      expect(related.map((s) => s.title), ['Style']);
      expect(await c.related('yt-antigo'), isEmpty);

      // Página completa: populares (pela busca, a mais popular primeiro)
      // e a discografia por tipo, sem repetidos.
      replies['/v1/artists/ts'] = {
        'name': 'Taylor Swift',
        'followers': {'total': 1000},
        'genres': ['pop'],
      };
      final full = await c.artist('spotify:artist:ts');
      expect(full.uri, 'spotify:artist:ts');
      expect(full.followers, 1000);
      expect(full.genres, ['pop']);
      expect(full.popular.map((s) => s.title), ['Style', 'Blank Space']);
      expect(full.popularity['spotify:track:style'], 80);
      replies['/v1/artists/ts/albums'] = {
        'items': [
          {
            'uri': 'spotify:album:1989',
            'name': '1989',
            'release_date': '2014-10-27',
            'total_tracks': 13,
          },
          {'uri': 'spotify:album:1989b', 'name': '1989', 'total_tracks': 13},
        ],
        'next': 'https://api.spotify.com/v1/...',
      };
      final (more, hasMore) = await c.releases(
        'spotify:artist:ts',
        ReleaseGroup.album,
        offset: 10,
      );
      expect(more.single.year, '2014');
      expect(more.single.tracks, 13);
      expect(hasMore, isTrue);
      expect(asked.last.queryParameters, containsPair('offset', '10'));

      final songsOnly = await c.search('blank');
      expect(songsOnly.first.videoId, 'spotify:track:blank');
    });
  });

  group('sessão do Spotify que dura', () {
    late FakeBridge bridge;
    late Clock clock;
    late SharedPreferences prefs;
    late List<Map<String, String>> tokenCalls;
    late List<String?> bearers;
    var renewStatus = 200;
    var n = 0;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      bridge = FakeBridge()
        ..grant = () => const SpotifyGrant(code: 'c0de', verifier: 'v3r');
      clock = Clock();
      tokenCalls = [];
      bearers = [];
      renewStatus = 200;
      n = 0;
    });

    SpotifyRemote make({String id = 'cid'}) => SpotifyRemote(
      startTimeout: const Duration(milliseconds: 50),
      clientId: () => id,
      bridge: bridge,
      prefs: prefs,
      clock: clock.call,
      client: MockClient((req) async {
        if (req.url.host == 'accounts.spotify.com') {
          final body = req.bodyFields;
          tokenCalls.add(body);
          if (body['grant_type'] == 'refresh_token' && renewStatus != 200) {
            return http.Response('{"error":"invalid_grant"}', renewStatus);
          }
          n++;
          return http.Response(
            jsonEncode({
              'access_token': 'acc$n',
              'expires_in': 3600,
              // A renovação às vezes não manda outra: fica a de antes.
              if (body['grant_type'] == 'authorization_code')
                'refresh_token': 'ref$n',
            }),
            200,
          );
        }
        bearers.add(req.headers['Authorization']);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({'display_name': 'Irmã', 'product': 'premium'}),
          ),
          200,
        );
      }),
    );

    test(
      'já conecta ao Spotify antes de tocar (só com a conta conectada)',
      () async {
        final r = make();
        await r.warmUp();
        expect(bridge.log.where((l) => l.startsWith('connect')), isEmpty);
        await r.login();
        final again = make();
        await again.warmUp();
        expect(bridge.log.where((l) => l.startsWith('connect')), hasLength(1));
        // Já conectado: não conecta de novo.
        await again.warmUp();
        expect(bridge.log.where((l) => l.startsWith('connect')), hasLength(1));
      },
    );

    test('entra uma vez e continua conectada ao abrir de novo', () async {
      final r = make();
      await r.login();
      expect(tokenCalls.single, {
        'grant_type': 'authorization_code',
        'code': 'c0de',
        'redirect_uri': spotifyRedirectUrl,
        'client_id': 'cid',
        'code_verifier': 'v3r',
      });
      expect(bearers, ['Bearer acc1']);

      // Fechou e abriu o app: já sabe quem é, sem login.
      final again = make();
      expect(again.loggedIn, isTrue);
      expect(again.accountName, 'Irmã');
      expect(again.accountProduct, 'premium');
      await again.webGet('/v1/me');
      expect(bearers.last, 'Bearer acc1');
      expect(bridge.logins, 1);

      // Passou da hora: renova sozinha, sem abrir o login.
      clock.tick(3600);
      await again.webGet('/v1/me');
      expect(tokenCalls.last, {
        'grant_type': 'refresh_token',
        'refresh_token': 'ref1',
        'client_id': 'cid',
      });
      expect(bearers.last, 'Bearer acc2');
      expect(bridge.logins, 1);
      // E a renovação continua guardada para a próxima vez.
      clock.tick(3600);
      await make().webGet('/v1/me');
      expect(tokenCalls.last['refresh_token'], 'ref1');
      expect(bearers.last, 'Bearer acc3');
    });

    test('várias perguntas juntas abrem o login uma vez só', () async {
      final r = make();
      await Future.wait([
        r.webGet('/v1/a'),
        r.webGet('/v1/b'),
        r.webGet('/v1/c'),
      ]);
      expect(bridge.logins, 1);
      expect(bearers, everyElement('Bearer acc1'));
    });

    test('acesso tirado no Spotify: pede login de novo', () async {
      await make().login();
      renewStatus = 400;
      clock.tick(3600);
      final r = make();
      await r.webGet('/v1/me');
      expect(bridge.logins, 2);
      expect(r.loggedIn, isTrue);
    });

    test('sem internet na renovação não desconecta', () async {
      await make().login();
      renewStatus = 503;
      clock.tick(3600);
      final r = make();
      await expectLater(r.webGet('/v1/me'), throwsA(isA<RemoteUnavailable>()));
      expect(r.loggedIn, isTrue);
      expect(bridge.logins, 1);
    });

    test('sair esquece a conta; outro Client ID começa do zero', () async {
      final r = make();
      await r.login();
      r.logout();
      expect(r.loggedIn, isFalse);
      expect(r.accountName, isNull);
      expect(make().loggedIn, isFalse);

      await make().login();
      final other = make(id: 'outro');
      await other.webGet('/v1/me');
      expect(bridge.logins, 3);
      expect(other.accountName, isNull);
    });

    test('se o login que dura não der, usa o de 1 hora', () async {
      bridge.grant = () => throw MissingPluginException();
      final r = make();
      await r.webGet('/v1/me');
      expect(bearers.single, 'Bearer tok1');
      expect(tokenCalls, isEmpty);
    });

    test('cancelou a tela de login: avisa', () async {
      bridge.grant = () => throw const SpotifyLoginCancelled();
      await expectLater(
        make().login(),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.message.key,
            'message',
            contains('cancelado'),
          ),
        ),
      );
    });
  });
}
