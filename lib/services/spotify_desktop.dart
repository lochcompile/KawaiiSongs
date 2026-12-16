import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';
import 'app_log.dart';
import 'remote_player.dart';
import 'spotify_remote.dart';

/// O que o KawaiiSongs pede ao Spotify no computador: ver o tipo de conta,
/// ver o que está tocando e mandar tocar, pausar e pular.
const spotifyDesktopScopes =
    'user-read-private user-read-playback-state user-modify-playback-state';

/// A porta do computador onde o login do Spotify devolve a resposta (o
/// endereço precisa estar cadastrado no painel do Spotify).
const spotifyDesktopPort = 43519;

/// O endereço de volta do login no computador.
const spotifyDesktopRedirect = 'http://127.0.0.1:$spotifyDesktopPort/callback';

/// Spotify no computador (Windows): não existe o kit do celular, então o
/// KawaiiSongs usa o jeito oficial da API do Spotify: o login abre no
/// navegador e as músicas tocam no app do Spotify do computador (ele toca,
/// o KawaiiSongs manda). Precisa de Premium para escolher a música.
class DesktopSpotifyBridge implements SpotifyBridge {
  DesktopSpotifyBridge({
    Future<bool> Function(Uri url)? open,
    Future<bool> Function()? startSpotify,
    this.port = spotifyDesktopPort,
    this.wait = const Duration(seconds: 1),
    this.loginTimeout = const Duration(minutes: 5),
    Random? random,
  }) : _open = open ?? _launch,
       _startSpotify = startSpotify ?? _startSpotifyApp,
       _random = random ?? Random.secure();

  final Future<bool> Function(Uri url) _open;
  final Future<bool> Function() _startSpotify;
  final Random _random;
  final int port;

  /// Entre uma olhada e outra no Spotify.
  final Duration wait;

  /// Quanto esperar a pessoa terminar o login no navegador.
  final Duration loginTimeout;

  /// Quem fala com a API (com o login da pessoa). Ligado logo depois de
  /// montar o [SpotifyRemote].
  late SpotifyRemote remote;

  String? _device;

  @override
  String get redirectUrl => 'http://127.0.0.1:$port/callback';

  @override
  Future<bool> isInstalled() async => true;

  /// Nada a fazer: o aparelho que vai tocar é escolhido na hora de tocar.
  @override
  Future<void> connect(String clientId) async {}

  @override
  Future<SpotifyGrant> authorize(String clientId) async {
    final verifier = _randomText(64);
    final challenge = base64Url
        .encode(sha256.convert(ascii.encode(verifier)).bytes)
        .replaceAll('=', '');
    final state = _randomText(16);
    HttpServer server;
    try {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    } catch (e) {
      appLog.add('Spotify', 'porta $port ocupada: $e');
      throw RemoteUnavailable(
        Msg(
          'A porta {port} do computador está ocupada. Feche o outro '
          'KawaiiSongs e tente de novo.',
          {'port': port},
        ),
        '$e',
      );
    }
    try {
      final url = Uri.https('accounts.spotify.com', '/authorize', {
        'client_id': clientId,
        'response_type': 'code',
        'redirect_uri': redirectUrl,
        'code_challenge_method': 'S256',
        'code_challenge': challenge,
        'state': state,
        'scope': spotifyDesktopScopes,
      });
      appLog.add('Spotify', 'abrindo o login do Spotify no navegador');
      if (!await _open(url)) {
        throw RemoteUnavailable(const Msg('Não deu para abrir o navegador.'));
      }
      final Map<String, String> answer;
      try {
        answer = await _callback(server).timeout(loginTimeout);
      } on TimeoutException {
        throw const SpotifyLoginCancelled();
      }
      if (answer['state'] != state) {
        throw RemoteUnavailable(
          const Msg('O login do Spotify não deu certo. Tente de novo.'),
          'state diferente',
        );
      }
      final error = answer['error'];
      if (error == 'access_denied') throw const SpotifyLoginCancelled();
      final code = answer['code'];
      if (error != null || code == null) {
        throw RemoteUnavailable(
          const Msg('O login do Spotify não deu certo. Tente de novo.'),
          error ?? 'sem código',
        );
      }
      return SpotifyGrant(code: code, verifier: verifier);
    } finally {
      await server.close(force: true);
    }
  }

  /// Espera o navegador voltar com a resposta do login.
  Future<Map<String, String>> _callback(HttpServer server) async {
    await for (final req in server) {
      if (req.uri.path != '/callback') {
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
        continue;
      }
      final q = req.uri.queryParameters;
      final ok = q['code'] != null;
      req.response.headers.contentType = ContentType.html;
      req.response.write(_page(ok));
      await req.response.close();
      return q;
    }
    throw const SpotifyLoginCancelled();
  }

  static String _page(bool ok) =>
      '<!doctype html><meta charset="utf-8"><title>KawaiiSongs</title>'
      '<body style="font-family:sans-serif;background:#ffe4ee;color:#6e2c47;'
      'text-align:center;padding-top:80px"><h1>${ok ? '♡' : '×'}</h1><p>'
      '${ok ? 'Pronto! Pode voltar para o KawaiiSongs.<br>Done! You can go back to KawaiiSongs.' : 'O login não deu certo. Volte ao KawaiiSongs e tente de novo.'}'
      '</p></body>';

  /// Login antigo (de 1 hora) não existe no computador.
  @override
  Future<String> token(String clientId) async => throw RemoteUnavailable(
    const Msg('O login do Spotify não deu certo. Tente de novo.'),
  );

  @override
  Future<void> play(String uri) async {
    // O Spotify do computador acabou de abrir: às vezes ele aparece na
    // lista um pouquinho antes de aceitar ordens. Tenta mais umas vezes.
    late http.Response res;
    for (var attempt = 0; attempt < 5; attempt++) {
      final device = await _pickDevice();
      res = await _send(
        'PUT',
        '/v1/me/player/play',
        {'device_id': device},
        {
          'uris': [uri],
        },
      );
      if (res.statusCode != 404) break;
      appLog.add('Spotify', 'o Spotify do computador ainda não respondeu');
      _device = null;
      await Future<void>.delayed(wait * 2);
    }
    _check(res, 'play');
  }

  @override
  Future<void> pause() async =>
      _check(await _send('PUT', '/v1/me/player/pause'), 'pause');

  @override
  Future<void> resume() async {
    final d = _device;
    _check(
      await _send('PUT', '/v1/me/player/play', {'device_id': ?d}),
      'resume',
    );
  }

  @override
  Future<void> seek(Duration to) async => _check(
    await _send('PUT', '/v1/me/player/seek', {
      'position_ms': '${to.inMilliseconds}',
    }),
    'seek',
  );

  @override
  Future<void> repeatOff() async => _check(
    await _send('PUT', '/v1/me/player/repeat', {'state': 'off'}),
    'repeat',
  );

  /// O que está tocando no Spotify (a API não avisa sozinha: o KawaiiSongs
  /// pergunta de pouquinho em pouquinho).
  @override
  Stream<RemoteState> states() async* {
    var playing = true;
    while (true) {
      if (remote.loggedIn) {
        try {
          final res = await _send('GET', '/v1/me/player');
          if (res.statusCode == 200) {
            final s = parseSpotifyPlayer(
              jsonDecode(utf8.decode(res.bodyBytes)),
            );
            playing = s.playing;
            yield s;
          } else if (res.statusCode == 204) {
            playing = false;
            yield const RemoteState(
              key: null,
              playing: false,
              position: Duration.zero,
              duration: Duration.zero,
            );
          }
        } catch (_) {
          // Sem internet por um instante: tenta na próxima.
        }
      }
      // Pausado, olha com menos pressa.
      await Future<void>.delayed(playing ? wait : wait * 3);
    }
  }

  /// O app do Spotify do computador (ou outro aparelho da conta) que vai
  /// tocar. Se nenhum estiver aberto, abre o Spotify do computador.
  Future<String> _pickDevice() async {
    final known = _device;
    if (known != null) return known;
    String? seen;
    for (var i = 0; i < 25; i++) {
      final res = await _send('GET', '/v1/me/player/devices');
      if (res.statusCode == 200) {
        final json = jsonDecode(utf8.decode(res.bodyBytes));
        final pick = pickSpotifyDevice(json, host: _host());
        if (pick != null) {
          appLog.add('Spotify', 'vai tocar em: ${pick.$2}');
          return _device = pick.$1;
        }
        final all = describeSpotifyDevices(json);
        if (all != seen) {
          seen = all;
          appLog.add(
            'Spotify',
            'aparelhos da conta: ${all.isEmpty ? 'nenhum' : all} '
                '(nenhum é este computador)',
          );
        }
      } else {
        _check(res, 'devices');
      }
      if (i == 0) {
        appLog.add('Spotify', 'abrindo o Spotify do computador');
        if (!await _startSpotify()) break;
      }
      await Future<void>.delayed(wait);
    }
    throw RemoteUnavailable(
      const Msg(
        'Abra o app do Spotify no computador e entre na conta. Depois toque '
        'de novo.',
      ),
    );
  }

  static String? _host() {
    try {
      return Platform.localHostname;
    } catch (_) {
      return null;
    }
  }

  Future<http.Response> _send(
    String method,
    String path, [
    Map<String, String>? query,
    Object? body,
  ]) => remote.webSend(method, path, query: query, body: body);

  void _check(http.Response res, String what) {
    final code = res.statusCode;
    if (code >= 200 && code < 300) return;
    final text = utf8.decode(res.bodyBytes);
    final detail =
        '$what $code ${text.length > 160 ? text.substring(0, 160) : text}';
    appLog.add('Spotify', 'API: $detail');
    if (code == 403) {
      throw RemoteUnavailable(
        const Msg(
          'O Spotify não tocou. Para escolher a música é preciso ter o '
          'Spotify Premium.',
        ),
        detail,
      );
    }
    if (code == 404) {
      _device = null;
      throw RemoteUnavailable(
        const Msg(
          'Abra o app do Spotify no computador e entre na conta. Depois toque '
          'de novo.',
        ),
        detail,
      );
    }
    throw RemoteUnavailable(
      const Msg('O Spotify não respondeu. Tente de novo.'),
      detail,
    );
  }

  String _randomText(int n) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    return String.fromCharCodes(
      List.generate(n, (_) => chars.codeUnitAt(_random.nextInt(chars.length))),
    );
  }

  static Future<bool> _launch(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  /// Abre o Spotify do computador minimizado (sem tampar o KawaiiSongs); se
  /// não achar o programa, abre pelo endereço "spotify:".
  static Future<bool> _startSpotifyApp() async {
    final appData = Platform.environment['APPDATA'];
    if (Platform.isWindows && appData != null) {
      final exe = File('$appData\\Spotify\\Spotify.exe');
      if (exe.existsSync()) {
        try {
          await Process.start(exe.path, const [
            '--minimized',
          ], mode: ProcessStartMode.detached);
          return true;
        } catch (_) {}
      }
    }
    return _launch(Uri.parse('spotify:'));
  }
}

/// O aparelho que vai tocar: só o app do Spotify de um computador (nunca
/// uma caixinha de som ou o celular de alguém da conta). De preferência o
/// deste computador ([host]), senão o que já está tocando. (id, nome)
(String, String)? pickSpotifyDevice(Object? json, {String? host}) {
  final list = [
    for (final d in ((json as Map?)?['devices'] as List? ?? const []))
      if (d is Map &&
          d['id'] is String &&
          d['is_restricted'] != true &&
          d['type'] == 'Computer')
        d,
  ];
  if (list.isEmpty) return null;
  final me = host?.trim().toLowerCase();
  final pick =
      (me == null || me.isEmpty
          ? null
          : list
                .where(
                  (d) =>
                      (d['name'] as String? ?? '').trim().toLowerCase() == me,
                )
                .firstOrNull) ??
      list.where((d) => d['is_active'] == true).firstOrNull ??
      list.first;
  return (pick['id'] as String, pick['name'] as String? ?? 'Spotify');
}

/// Os aparelhos da conta, para o registro: "Echo da sala (Speaker), …".
String describeSpotifyDevices(Object? json) => [
  for (final d in ((json as Map?)?['devices'] as List? ?? const []))
    if (d is Map) '${d['name']} (${d['type']})',
].join(', ');

/// O que o Spotify conta que está tocando (GET /v1/me/player).
RemoteState parseSpotifyPlayer(Object? json) {
  final j = json as Map? ?? const {};
  final item = j['item'] as Map?;
  final linked = (item?['linked_from'] as Map?)?['uri'] as String?;
  return RemoteState(
    key: item == null ? null : (linked ?? item['uri'] as String?),
    playing: j['is_playing'] == true,
    position: Duration(milliseconds: (j['progress_ms'] as num?)?.toInt() ?? 0),
    duration: Duration(
      milliseconds: (item?['duration_ms'] as num?)?.toInt() ?? 0,
    ),
    repeating: (j['repeat_state'] as String? ?? 'off') != 'off',
  );
}
