import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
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
import 'package:kawaii_songs/services/ytmusic_app_remote.dart';
import 'package:kawaii_songs/l10n/l10n.dart';

import 'fakes.dart';

/// Relógio que a gente avança na mão.
class Clock {
  DateTime now = DateTime(2026, 12, 13, 20);
  DateTime call() => now;
  void tick(int seconds) => now = now.add(Duration(seconds: seconds));
}

class Tracked extends TrackingRemote {
  Tracked(Clock clock) : super(clock: clock.call);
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
  Future<void> seek(Duration to) async {}
}

RemoteState st(String? key, int pos, {int dur = 200, bool playing = true}) =>
    RemoteState(
      key: key,
      playing: playing,
      position: Duration(seconds: pos),
      duration: Duration(seconds: dur),
    );

class FakeBridge implements SpotifyBridge {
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

  @override
  Future<String> token(String clientId) async => 'tok${++tokens}';
  @override
  Future<void> play(String uri) async => log.add('play $uri');
  @override
  Future<void> pause() async => log.add('pause');
  @override
  Future<void> resume() async => log.add('resume');
  @override
  Future<void> seek(Duration to) async => log.add('seek');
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

    test(
      'sem saber a faixa (YouTube Music): a primeira que muda é a nossa',
      () async {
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
      },
    );
  });

  group('Spotify', () {
    late FakeBridge bridge;
    late List<http.Request> sent;
    late Object reply;
    var clientId = 'cid';

    SpotifyRemote make({int status = 200}) => SpotifyRemote(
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

  group('YouTube Music oficial', () {
    const channel = MethodChannel('app.kawaiisongs/ytmusic_app');
    late List<MethodCall> calls;
    late bool access;
    Map<String, Object?>? state;

    setUp(() {
      calls = [];
      access = true;
      state = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'isInstalled' => true,
              'hasAccess' => access,
              'play' => true,
              'state' => state,
              _ => true,
            };
          });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final song = Song.online(videoId: 'yt9', title: 'Style', artist: 'TS');

    test('abre a música no app e acompanha pelo Android', () async {
      final r = YtMusicAppRemote(pollEvery: const Duration(milliseconds: 5));
      addTearDown(r.dispose);
      final out = <RemotePlayback>[];
      r.playback.listen(out.add);
      await r.play(song);
      final play = calls.lastWhere((c) => c.method == 'play');
      expect(play.arguments, {'videoId': 'yt9'});
      state = {
        'title': 'Style',
        'artist': 'TS',
        'durationMs': 231000,
        'positionMs': 4000,
        'playing': true,
      };
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(out, isNotEmpty);
      expect(out.last.position, const Duration(seconds: 4));
      expect(out.last.duration, const Duration(seconds: 231));
      await r.pause();
      expect(calls.map((c) => c.method), contains('pause'));
    });

    test('sem a permissão, explica onde dar', () async {
      access = false;
      final r = YtMusicAppRemote();
      addTearDown(r.dispose);
      await expectLater(
        r.play(song),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.message.key,
            'message',
            contains('Dar permissão'),
          ),
        ),
      );
      expect(calls.where((c) => c.method == 'play'), isEmpty);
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
        final res = await SpotifyCatalog(r).search('taylor swift');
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
      'no modo Spotify a busca vem dele; se falhar, do YouTube Music',
      () async {
        var useSpotify = true;
        final yt = FakeOnline()
          ..musicFor = {
            'oi': const MusicSearch(
              sections: [
                MusicSection('YT', [
                  MusicItem(kind: MusicKind.artist, title: 'YT'),
                ]),
              ],
            ),
          };
        final routed = RoutedOnline(
          yt,
          SpotifyCatalog(make()),
          useSpotify: () => useSpotify,
        );
        expect((await routed.searchMusic('oi')).top!.title, 'Blank Space');
        replies.remove('/v1/search');
        expect((await routed.searchMusic('oi')).sections.single.title, 'YT');
        useSpotify = false;
        expect((await routed.searchMusic('oi')).sections.single.title, 'YT');
        expect(await routed.related('spotify:track:x'), isEmpty);
      },
    );
  });
}
