import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kawaii_songs/models/song.dart';
import 'package:kawaii_songs/services/remote_player.dart';
import 'package:kawaii_songs/services/spotify_desktop.dart';
import 'package:kawaii_songs/services/spotify_remote.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Uma porta livre do computador para o login de teste.
Future<int> freePort() async {
  final s = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final p = s.port;
  await s.close();
  return p;
}

void main() {
  group('Spotify no computador', () {
    test('o login abre no navegador e volta com o código (PKCE)', () async {
      final port = await freePort();
      Uri? opened;
      final bridge = DesktopSpotifyBridge(
        port: port,
        open: (url) async {
          opened = url;
          // O "navegador": a pessoa aceita e o Spotify volta para o app.
          final back = Uri.parse(url.queryParameters['redirect_uri']!).replace(
            queryParameters: {
              'code': 'c0de',
              'state': url.queryParameters['state'],
            },
          );
          unawaited(http.get(back));
          return true;
        },
      );
      expect(bridge.redirectUrl, 'http://127.0.0.1:$port/callback');
      final g = await bridge.authorize('cid');
      expect(g.code, 'c0de');
      final q = opened!.queryParameters;
      expect(opened!.host, 'accounts.spotify.com');
      expect(q['client_id'], 'cid');
      expect(q['code_challenge_method'], 'S256');
      expect(q['scope'], contains('user-modify-playback-state'));
      final challenge = base64Url
          .encode(sha256.convert(ascii.encode(g.verifier!)).bytes)
          .replaceAll('=', '');
      expect(q['code_challenge'], challenge);
    });

    test('recusar no navegador cancela o login', () async {
      final port = await freePort();
      final bridge = DesktopSpotifyBridge(
        port: port,
        open: (url) async {
          final back = Uri.parse(url.queryParameters['redirect_uri']!).replace(
            queryParameters: {
              'error': 'access_denied',
              'state': url.queryParameters['state'],
            },
          );
          unawaited(http.get(back));
          return true;
        },
      );
      expect(bridge.authorize('cid'), throwsA(isA<SpotifyLoginCancelled>()));
    });

    test('toca só num computador, de preferência este', () {
      // Uma caixinha de som da conta nunca é escolhida.
      expect(
        pickSpotifyDevice({
          'devices': [
            {
              'id': 'echo',
              'name': '2º Echo',
              'type': 'Speaker',
              'is_active': true,
            },
          ],
        }),
        isNull,
      );
      final two = {
        'devices': [
          {'id': 'echo', 'name': 'Echo', 'type': 'Speaker'},
          {
            'id': 'outro',
            'name': 'NOTEBOOK',
            'type': 'Computer',
            'is_active': true,
          },
          {'id': 'pc', 'name': 'DESKTOP-ABC', 'type': 'Computer'},
        ],
      };
      expect(pickSpotifyDevice(two, host: 'desktop-abc'), (
        'pc',
        'DESKTOP-ABC',
      ));
      expect(pickSpotifyDevice(two), ('outro', 'NOTEBOOK'));
      expect(pickSpotifyDevice({'devices': []}), isNull);
      expect(describeSpotifyDevices(two), contains('Echo (Speaker)'));
    });

    test('lê o que está tocando', () {
      final s = parseSpotifyPlayer({
        'is_playing': true,
        'progress_ms': 61000,
        'repeat_state': 'track',
        'item': {
          'uri': 'spotify:track:br',
          'duration_ms': 200000,
          'linked_from': {'uri': 'spotify:track:pedida'},
        },
      });
      expect(s.key, 'spotify:track:pedida');
      expect(s.playing, isTrue);
      expect(s.position, const Duration(seconds: 61));
      expect(s.duration, const Duration(seconds: 200));
      expect(s.repeating, isTrue);
    });

    test(
      'tocar abre o Spotify do computador se nenhum estiver aberto',
      () async {
        SharedPreferences.setMockInitialValues({
          'spotify.session': jsonEncode({
            'token': 'tok',
            'expires': DateTime.now()
                .add(const Duration(hours: 1))
                .millisecondsSinceEpoch,
            'refresh': 'ref',
            'client': 'cid',
            'account': 'Irmã',
            'product': 'premium',
          }),
        });
        final prefs = await SharedPreferences.getInstance();
        var started = 0;
        final calls = <String>[];
        final bridge = DesktopSpotifyBridge(
          wait: const Duration(milliseconds: 1),
          startSpotify: () async {
            started++;
            return true;
          },
        );
        final r = SpotifyRemote(
          clientId: () => 'cid',
          bridge: bridge,
          prefs: prefs,
          startTimeout: const Duration(milliseconds: 200),
          client: MockClient((req) async {
            calls.add('${req.method} ${req.url.path}');
            expect(req.headers['Authorization'], 'Bearer tok');
            return switch (req.url.path) {
              // Na primeira olhada nada aberto; depois o Spotify aparece.
              '/v1/me/player/devices' => http.Response(
                jsonEncode({
                  'devices': [
                    {'id': 'echo', 'name': 'Echo', 'type': 'Speaker'},
                    if (started > 0)
                      {'id': 'pc', 'name': 'PC', 'type': 'Computer'},
                  ],
                }),
                200,
              ),
              '/v1/me/player/play' => () {
                expect(req.url.queryParameters['device_id'], 'pc');
                if (req.body.isNotEmpty) {
                  expect(jsonDecode(req.body), {
                    'uris': ['spotify:track:abc'],
                  });
                }
                return http.Response('', 204);
              }(),
              '/v1/me/player' => http.Response(
                jsonEncode({
                  'is_playing': true,
                  'progress_ms': 1000,
                  'item': {'uri': 'spotify:track:abc', 'duration_ms': 180000},
                }),
                200,
              ),
              _ => http.Response('', 204),
            };
          }),
        );
        bridge.remote = r;
        await r.play(
          Song.online(videoId: 'spotify:track:abc', title: 'Um', artist: 'A'),
        );
        expect(started, 1);
        expect(calls, contains('PUT /v1/me/player/play'));
        // Pausar e continuar também vão pela API.
        await r.pause();
        await r.resume();
        expect(calls, contains('PUT /v1/me/player/pause'));
        r.dispose();
      },
    );

    test('Spotify Grátis: avisa que precisa de Premium', () async {
      SharedPreferences.setMockInitialValues({
        'spotify.session': jsonEncode({
          'token': 'tok',
          'expires': DateTime.now()
              .add(const Duration(hours: 1))
              .millisecondsSinceEpoch,
          'client': 'cid',
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final bridge = DesktopSpotifyBridge(
        wait: const Duration(milliseconds: 1),
      );
      final r = SpotifyRemote(
        clientId: () => 'cid',
        bridge: bridge,
        prefs: prefs,
        client: MockClient(
          (req) async => req.url.path == '/v1/me/player/devices'
              ? http.Response(
                  '{"devices":[{"id":"pc","name":"PC","type":"Computer"}]}',
                  200,
                )
              : http.Response(
                  '{"error":{"status":403,"reason":"PREMIUM_REQUIRED"}}',
                  403,
                ),
        ),
      );
      bridge.remote = r;
      expect(
        () => r.play(
          Song.online(videoId: 'spotify:track:abc', title: 'Um', artist: 'A'),
        ),
        throwsA(
          isA<RemoteUnavailable>().having(
            (e) => e.message.key,
            'mensagem',
            contains('Premium'),
          ),
        ),
      );
    });
  });
}
