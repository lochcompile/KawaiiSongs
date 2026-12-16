import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spotify_sdk/spotify_sdk.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import 'discover_service.dart' show artistKey, titleKey;
import 'app_log.dart';
import 'remote_player.dart';

/// O endereço de volta cadastrado no painel do Spotify (igual ao do
/// AndroidManifest.xml).
const spotifyRedirectUrl = 'spotify-sdk://auth';

/// Client ID padrão (dá para trocar em Ajustes ou ao montar o app com
/// --dart-define=SPOTIFY_CLIENT_ID=...). Não é segredo: o Spotify trata o
/// app do celular como "público".
const spotifyDefaultClientId = String.fromEnvironment('SPOTIFY_CLIENT_ID');

/// O que o KawaiiSongs pede ao Spotify: controlar o app dele e ver o tipo de
/// conta (Premium ou Grátis).
const spotifyScopes = 'app-remote-control,user-read-private';

/// O que o KawaiiSongs usa do kit oficial do Spotify. Separado para os testes.
abstract class SpotifyBridge {
  /// O endereço de volta do login (cadastrado no painel do Spotify).
  String get redirectUrl;
  Future<bool> isInstalled();
  Future<void> connect(String clientId);

  /// Login que dura (PKCE): o código para trocar por uma chave que se renova.
  Future<SpotifyGrant> authorize(String clientId);

  /// Login antigo: uma chave que vale 1 hora (se o [authorize] não der).
  Future<String> token(String clientId);
  Future<void> play(String uri);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration to);

  /// Desliga o "repetir" do app do Spotify (a fila é do KawaiiSongs).
  Future<void> repeatOff();
  Stream<RemoteState> states();
}

/// O que volta do login: um código para trocar (com o [verifier]) ou a
/// própria chave.
class SpotifyGrant {
  const SpotifyGrant({
    this.code,
    this.verifier,
    this.accessToken,
    this.expiresIn,
    this.refreshToken,
  });
  final String? code;
  final String? verifier;
  final String? accessToken;
  final int? expiresIn;
  final String? refreshToken;
}

/// A pessoa fechou a tela de login do Spotify.
class SpotifyLoginCancelled implements Exception {
  const SpotifyLoginCancelled();
}

/// O kit oficial de verdade (Spotify App Remote + login do Spotify).
class SdkSpotifyBridge implements SpotifyBridge {
  @override
  String get redirectUrl => spotifyRedirectUrl;

  @override
  Future<bool> isInstalled() => SpotifySdk.isSpotifyInstalled();

  @override
  Future<void> connect(String clientId) async {
    final ok = await SpotifySdk.connectToSpotifyRemote(
      clientId: clientId,
      redirectUrl: spotifyRedirectUrl,
      scope: spotifyScopes,
      playerName: 'KawaiiSongs',
    );
    if (!ok) throw StateError('o Spotify recusou a conexão');
  }

  static const _login = MethodChannel('kawaii/spotify_login');

  @override
  Future<SpotifyGrant> authorize(String clientId) async {
    try {
      final r = await _login.invokeMapMethod<String, Object?>('authorize', {
        'clientId': clientId,
        'redirectUrl': spotifyRedirectUrl,
        'scopes': spotifyScopes,
      });
      return SpotifyGrant(
        code: r?['code'] as String?,
        verifier: r?['verifier'] as String?,
        accessToken: r?['accessToken'] as String?,
        expiresIn: r?['expiresIn'] as int?,
        refreshToken: r?['refreshToken'] as String?,
      );
    } on PlatformException catch (e) {
      if (e.code == 'cancelled') throw const SpotifyLoginCancelled();
      rethrow;
    }
  }

  @override
  Future<String> token(String clientId) => SpotifySdk.getAccessToken(
    clientId: clientId,
    redirectUrl: spotifyRedirectUrl,
    scope: spotifyScopes,
  );

  String? _lastSeen;

  @override
  Future<void> play(String uri) => SpotifySdk.play(spotifyUri: uri);
  @override
  Future<void> pause() => SpotifySdk.pause();
  @override
  Future<void> resume() => SpotifySdk.resume();
  @override
  Future<void> seek(Duration to) =>
      SpotifySdk.seekTo(positionedMilliseconds: to.inMilliseconds);

  @override
  Future<void> repeatOff() =>
      SpotifySdk.setRepeatMode(repeatMode: SpotifyRepeatMode.off);

  @override
  Stream<RemoteState> states() => SpotifySdk.subscribePlayerState().map((p) {
    final t = p.track;
    final seen = '${t?.uri}|${p.isPaused}';
    if (seen != _lastSeen) {
      _lastSeen = seen;
      appLog.add(
        'Spotify',
        t == null
            ? 'nada tocando'
            : '${p.isPaused ? 'pausado' : 'tocando'}: ${t.name} — '
                  '${t.artist.name} (${t.uri}'
                  '${t.linkedFromUri == null ? '' : ', pedida ${t.linkedFromUri}'})',
      );
    }
    return RemoteState(
      // O Spotify às vezes troca a faixa por outra igual do seu país; o
      // linkedFromUri é a que pedimos.
      key: t == null ? null : (t.linkedFromUri ?? t.uri),
      playing: !p.isPaused,
      position: Duration(milliseconds: p.playbackPosition),
      duration: Duration(milliseconds: t?.duration ?? 0),
      repeating: p.playbackOptions.repeatMode != SpotifyRepeatMode.off,
    );
  });
}

/// Toca pelo app do Spotify (conta Premium: sem anúncios, qualquer música).
/// As músicas guardadas de antes (sem endereço do Spotify) são achadas pelo
/// nome e artista.
class SpotifyRemote extends TrackingRemote {
  SpotifyRemote({
    required this._clientId,
    SpotifyBridge? bridge,
    http.Client? client,
    this._prefs,
    super.clock,
    this.startTimeout = const Duration(seconds: 6),
    this.inFront,
    this.toFront,
  }) : _bridge = bridge ?? SdkSpotifyBridge(),
       _http = client ?? http.Client() {
    _loadSession();
  }

  final String Function() _clientId;
  final SpotifyBridge _bridge;
  final http.Client _http;
  final SharedPreferences? _prefs;
  bool _connected = false;

  /// O KawaiiSongs está na frente (aberto na tela)?
  final bool Function()? inFront;

  /// Traz o KawaiiSongs de volta para a frente.
  final Future<void> Function()? toFront;

  /// O Spotify só toca por trás: se a tela dele abriu por cima do
  /// KawaiiSongs enquanto a gente pedia para tocar, o KawaiiSongs volta.
  Future<void> _keepFront(bool wasFront) async {
    final check = inFront, back = toFront;
    if (!wasFront || check == null || back == null) return;
    // A tela do Spotify às vezes aparece um instantinho depois.
    for (final wait in const [Duration.zero, Duration(milliseconds: 1200)]) {
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      if (!check()) {
        appLog.add('Spotify', 'o Spotify abriu por cima; voltando ao app');
        await back();
        return;
      }
    }
  }

  // A sessão do Spotify, guardada no aparelho para não pedir login toda vez:
  // a chave (vale 1 hora) e a chave de renovar (dura até a pessoa sair).
  String? _token;
  DateTime? _expires;
  String? _refresh;
  String? _sessionClient;
  Future<String>? _asking;
  static const _kSession = 'spotify.session';
  Stream<RemoteState>? _states;

  /// Já achadas: nome+artista → endereço no Spotify.
  final Map<String, String> _found = {};

  @override
  String get name => 'Spotify';

  @override
  Stream<RemoteState> get states => _states ??= _bridge.states();

  @override
  void listenAgain() {
    _states = null; // uma escuta nova, da conexão nova
    super.listenAgain();
  }

  String _id() {
    final id = _clientId().trim();
    if (id.isEmpty) {
      throw RemoteUnavailable(
        const Msg(
          'Falta o Client ID do Spotify. Coloque em Ajustes (veja docs/SPOTIFY.md).',
        ),
      );
    }
    return id;
  }

  Future<void> _connect(String id) async {
    if (_connected) return;
    if (!await _bridge.isInstalled()) {
      appLog.add(
        'Spotify',
        'o kit diz que o app do Spotify não está instalado',
      );
      throw RemoteUnavailable(
        const Msg('O app do Spotify não está instalado neste celular.'),
      );
    }
    try {
      await _bridge.connect(id);
      _connected = true;
      appLog.add('Spotify', 'conectado ao app do Spotify');
    } catch (e) {
      appLog.add('Spotify', 'não conectou: ${_short(e)}');
      throw RemoteUnavailable(
        const Msg(
          'O Spotify não deixou conectar. Abra o Spotify e entre na conta; '
          'confira também o Client ID e se o seu e-mail está em "Users" no '
          'painel do Spotify (veja docs/SPOTIFY.md).',
        ),
        _short(e),
      );
    }
  }

  /// Conecta ao app do Spotify antes de a pessoa tocar uma música: acordar
  /// o Spotify por trás é a parte que mais demora. Só com a conta já
  /// conectada; se não der, tudo bem (tenta de novo na hora de tocar).
  Future<void> warmUp() async {
    if (_connected || !loggedIn || _clientId().trim().isEmpty) return;
    final wasFront = inFront?.call() ?? false;
    try {
      await _connect(_id());
    } catch (_) {
      return;
    }
    await _keepFront(wasFront);
  }

  /// Cada pedido de tocar ganha um número; um pedido antigo não insiste
  /// por cima de uma música escolhida depois.
  int _playing = 0;

  @override
  Future<void> play(Song song) async {
    final mine = ++_playing;
    final id = _id();
    final wasFront = inFront?.call() ?? false;
    await _connect(id);
    appLog.add('Spotify', 'pedido: ${song.title} — ${song.artist}');
    final uri = await find(song, id);
    if (mine != _playing) return;
    if (uri == null) {
      appLog.add('Spotify', 'não achei uma faixa igual; não toquei nada');
      throw RemoteUnavailable(
        Msg('Não achei "{title}" no Spotify.', {'title': song.title}),
      );
    }
    startTracking(expectedKey: uri);
    appLog.add('Spotify', 'mandei tocar $uri');
    try {
      await _bridge.play(uri);
      unawaited(_keepFront(wasFront));
    } catch (e) {
      if (mine != _playing) return;
      appLog.add('Spotify', 'erro ao tocar: ${_short(e)}; tentando de novo');
      // A conexão pode ter caído (o Spotify foi fechado): tenta mais uma vez.
      await _reconnectAndPlay(id, uri);
      unawaited(_keepFront(wasFront));
      return;
    }
    // O Spotify às vezes aceita o pedido e não toca (o app dele estava
    // dormindo ou a conexão ficou velha). Se ele não mostrar a música
    // começando, reconecta e pede de novo.
    if (await waitStarted(startTimeout) || mine != _playing) return;
    appLog.add('Spotify', 'o Spotify não começou $uri; pedindo de novo');
    await _reconnectAndPlay(id, uri);
    if (!await waitStarted(startTimeout) && mine == _playing) {
      appLog.add('Spotify', 'ainda sem notícia do Spotify sobre $uri');
    }
  }

  /// Quanto esperar o Spotify mostrar que a música começou.
  final Duration startTimeout;

  Future<void> _reconnectAndPlay(String id, String uri) async {
    _connected = false;
    try {
      await _connect(id);
      listenAgain();
      startTracking(expectedKey: uri);
      await _bridge.play(uri);
    } on RemoteUnavailable {
      rethrow;
    } catch (e) {
      appLog.add('Spotify', 'não tocou: ${_short(e)}');
      throw RemoteUnavailable(
        const Msg(
          'O Spotify não tocou. Para escolher a música é preciso ter o '
          'Spotify Premium.',
        ),
        _short(e),
      );
    }
  }

  /// Tem uma conta do Spotify conectada (fica salva entre as aberturas).
  bool get loggedIn => _refresh != null || _validToken != null;

  /// Nome da conta conectada.
  String? get accountName => _account;
  String? _account;

  /// Tipo de conta: 'premium', 'free'… (null se o Spotify não disse).
  String? get accountProduct => _product;
  String? _product;

  /// A conta conectada é Spotify Grátis: o Spotify escolhe as músicas.
  bool get isFree => _product != null && _product != 'premium';

  /// "Entrar com Spotify": pede o login (pelo app do Spotify) e diz de quem
  /// é a conta. Lança [RemoteUnavailable] com o motivo se não der.
  Future<String> login() async {
    final id = _id();
    if (!await _bridge.isInstalled()) {
      throw RemoteUnavailable(
        const Msg('O app do Spotify não está instalado neste celular.'),
      );
    }
    _clearSession();
    await _ask(() => _interactive(id));
    final me = await webGet('/v1/me');
    _account = (me['display_name'] as String?)?.trim().isNotEmpty == true
        ? me['display_name'] as String
        : (me['id'] as String? ?? 'Spotify');
    _product = me['product'] as String?;
    _saveSession();
    appLog.add(
      'Spotify',
      'entrou: $_account, conta ${_product ?? 'desconhecida'}'
          '${me['country'] == null ? '' : ', país ${me['country']}'}'
          '${_refresh == null ? ' (sem renovação: vale 1 hora)' : ''}',
    );
    return _account!;
  }

  /// "Sair": esquece a conta neste aparelho.
  void logout() {
    _clearSession();
    _account = null;
    _product = null;
    _saveSession();
    appLog.add('Spotify', 'saiu da conta');
  }

  String? get _validToken {
    final t = _token, exp = _expires;
    if (t == null) return null;
    if (exp != null && !now().isBefore(exp)) return null;
    return t;
  }

  /// A chave para a API: a guardada, senão renova sozinho, senão pede login.
  Future<String> _accessToken(String id) {
    if (_sessionClient != null && _sessionClient != id) {
      // Trocou o Client ID: a sessão antiga não vale mais.
      _clearSession();
      _account = null;
      _product = null;
    }
    final t = _validToken;
    if (t != null) return Future.value(t);
    return _ask(() async {
      final r = _refresh;
      if (r != null) {
        try {
          await _renew(id, r);
          return _token!;
        } on _Revoked catch (e) {
          appLog.add(
            'Spotify',
            'a renovação não vale mais ($e): login de novo',
          );
          _clearSession();
        }
      }
      await _interactive(id);
      return _token!;
    });
  }

  /// Um pedido de chave por vez (a página do artista pede várias coisas
  /// juntas; não abre o login várias vezes).
  Future<String> _ask(Future<String> Function() run) {
    return _asking ??= run().whenComplete(() => _asking = null);
  }

  Future<String> _interactive(String id) async {
    SpotifyGrant g;
    try {
      g = await _bridge.authorize(id);
    } on SpotifyLoginCancelled {
      throw RemoteUnavailable(const Msg('O login do Spotify foi cancelado.'));
    } on RemoteUnavailable {
      rethrow;
    } catch (e) {
      appLog.add(
        'Spotify',
        'login que dura não deu (${_short(e)}); uso o de 1 hora',
      );
      return _oneHour(id);
    }
    if (g.accessToken != null) {
      _setTokens(g.accessToken!, g.expiresIn, g.refreshToken, id);
      return _token!;
    }
    final code = g.code, verifier = g.verifier;
    if (code == null || verifier == null) return _oneHour(id);
    final res = await _tokenPost({
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': _bridge.redirectUrl,
      'client_id': id,
      'code_verifier': verifier,
    });
    if (res == null) return _oneHour(id);
    _setTokensFrom(res, id);
    appLog.add('Spotify', 'login feito; a sessão se renova sozinha');
    return _token!;
  }

  Future<String> _oneHour(String id) async {
    final t = await _getToken(id);
    _setTokens(t, 3600, null, id);
    return t;
  }

  Future<void> _renew(String id, String refresh) async {
    final res = await _tokenPost({
      'grant_type': 'refresh_token',
      'refresh_token': refresh,
      'client_id': id,
    }, renewing: true);
    _setTokensFrom(res!, id);
    appLog.add('Spotify', 'sessão renovada sozinha');
  }

  /// Fala com o login do Spotify. null se a troca do código não deu.
  Future<Map<String, dynamic>?> _tokenPost(
    Map<String, String> body, {
    bool renewing = false,
  }) async {
    http.Response res;
    try {
      res = await _http
          .post(Uri.https('accounts.spotify.com', '/api/token'), body: body)
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw RemoteUnavailable(
        const Msg('O Spotify não respondeu. Tente de novo.'),
        _short(e),
      );
    }
    final text = utf8.decode(res.bodyBytes);
    if (res.statusCode == 200) {
      return jsonDecode(text) as Map<String, dynamic>;
    }
    final detail =
        '${res.statusCode} ${text.length > 120 ? text.substring(0, 120) : text}';
    appLog.add('Spotify', 'login: $detail');
    if (renewing) {
      if (res.statusCode == 400 || res.statusCode == 401) {
        throw _Revoked(detail);
      }
      throw RemoteUnavailable(
        const Msg('O Spotify não respondeu. Tente de novo.'),
        detail,
      );
    }
    return null;
  }

  void _setTokensFrom(Map<String, dynamic> json, String id) => _setTokens(
    json['access_token'] as String,
    (json['expires_in'] as num?)?.toInt(),
    json['refresh_token'] as String? ?? _refresh,
    id,
  );

  void _setTokens(String token, int? expiresIn, String? refresh, String id) {
    _token = token;
    // Um minuto de folga, para não usar uma chave que vence no caminho.
    _expires = now().add(Duration(seconds: (expiresIn ?? 3600) - 60));
    _refresh = refresh;
    _sessionClient = id;
    _saveSession();
  }

  void _clearSession() {
    _token = null;
    _expires = null;
    _refresh = null;
    _sessionClient = null;
  }

  void _loadSession() {
    final raw = _prefs?.getString(_kSession);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      _token = j['token'] as String?;
      final exp = j['expires'] as int?;
      _expires = exp == null ? null : DateTime.fromMillisecondsSinceEpoch(exp);
      _refresh = j['refresh'] as String?;
      _sessionClient = j['client'] as String?;
      _account = j['account'] as String?;
      _product = j['product'] as String?;
    } catch (_) {
      // Sessão estragada: começa do zero.
    }
  }

  void _saveSession() {
    final prefs = _prefs;
    if (prefs == null) return;
    if (_token == null && _refresh == null && _account == null) {
      prefs.remove(_kSession);
      return;
    }
    prefs.setString(
      _kSession,
      jsonEncode({
        'token': _token,
        'expires': _expires?.millisecondsSinceEpoch,
        'refresh': _refresh,
        'client': _sessionClient,
        'account': _account,
        'product': _product,
      }),
    );
  }

  /// Pergunta à API oficial do Spotify (com o login da pessoa).
  Future<Map<String, dynamic>> webGet(
    String path, [
    Map<String, String>? query,
  ]) async {
    final id = _id();
    for (var attempt = 0; attempt < 2; attempt++) {
      final token = await _accessToken(id);
      final res = await _http
          .get(
            Uri.https('api.spotify.com', path, query),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 401) {
        // Venceu antes da hora: renova (ou pede login) e tenta de novo.
        _token = null;
        _expires = null;
        continue;
      }
      if (res.statusCode != 200) {
        final body = utf8.decode(res.bodyBytes);
        appLog.add('Spotify', 'API $path: ${res.statusCode}');
        throw RemoteUnavailable(
          const Msg('O Spotify não respondeu. Tente de novo.'),
          '$path ${res.statusCode} '
          '${body.length > 160 ? body.substring(0, 160) : body}',
        );
      }
      return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    }
    throw RemoteUnavailable(
      const Msg('O Spotify não respondeu. Tente de novo.'),
      '$path 401',
    );
  }

  /// Manda um pedido à API oficial do Spotify (tocar, pausar…) e devolve a
  /// resposta como veio. Se a chave venceu, renova e tenta de novo.
  Future<http.Response> webSend(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final id = _id();
    late http.Response res;
    for (var attempt = 0; attempt < 2; attempt++) {
      final token = await _accessToken(id);
      final req = http.Request(
        method,
        Uri.https('api.spotify.com', path, query),
      )..headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(body);
      }
      try {
        res = await http.Response.fromStream(
          await _http.send(req).timeout(const Duration(seconds: 12)),
        );
      } catch (e) {
        throw RemoteUnavailable(
          const Msg('O Spotify não respondeu. Tente de novo.'),
          _short(e),
        );
      }
      if (res.statusCode != 401) return res;
      _token = null;
      _expires = null;
    }
    return res;
  }

  /// O endereço da mesma música no Spotify (pela busca oficial dele).
  @visibleForTesting
  Future<String?> find(Song song, String clientId) async {
    // Música que já veio do Spotify (busca no modo Spotify).
    final vid = song.videoId;
    if (vid != null && vid.startsWith('spotify:track:')) {
      appLog.add('Spotify', 'já é do Spotify: $vid');
      return vid;
    }
    final cacheKey = '${artistKey(song.artist)}|${titleKey(song.title)}';
    final cached = _found[cacheKey];
    if (cached != null) {
      appLog.add('Spotify', 'já achada antes: $cached');
      return cached;
    }
    final hasArtist = song.artist != Song.unknownArtist;
    final queries = [
      if (hasArtist) 'track:"${song.title}" artist:"${song.artist}"',
      [song.title, if (hasArtist) song.artist].join(' '),
    ];
    for (final q in queries) {
      final json = await webGet('/v1/search', {
        'q': q,
        'type': 'track',
        'limit': '8',
        'market': 'from_token',
      });
      final items = parseSpotifyTracks(json);
      appLog.add(
        'Spotify',
        'busca "$q": ${items.isEmpty ? 'nada' : items.take(3).map((t) => '${t.name} — ${t.artists.join(', ')}').join(' | ')}',
      );
      final best = _best(items, song);
      if (best != null) {
        appLog.add(
          'Spotify',
          'escolhi: ${best.name} — ${best.artists.join(', ')} (${best.uri})',
        );
        return _found[cacheKey] = best.uri;
      }
    }
    return null;
  }

  Future<String> _getToken(String clientId) async {
    try {
      return await _bridge.token(clientId);
    } catch (e) {
      throw RemoteUnavailable(
        const Msg(
          'O Spotify não deixou conectar. Abra o Spotify e entre na conta; '
          'confira também o Client ID e se o seu e-mail está em "Users" no '
          'painel do Spotify (veja docs/SPOTIFY.md).',
        ),
        _short(e),
      );
    }
  }

  @override
  Future<void> pause() => _bridge.pause();
  @override
  Future<void> resume() => _bridge.resume();
  @override
  Future<void> seek(Duration to) {
    noteSeek();
    return _bridge.seek(to);
  }

  DateTime? _repeatOffAt;

  /// O "repetir" do Spotify recomeçaria a música sem parar: desliga (a
  /// fila, o repetir e o rádio são do KawaiiSongs).
  @override
  void onRemoteRepeating() {
    final at = _repeatOffAt;
    if (at != null && now().difference(at) < const Duration(seconds: 30)) {
      return;
    }
    _repeatOffAt = now();
    appLog.add('Spotify', 'o "repetir" do Spotify estava ligado; desliguei');
    _bridge.repeatOff().catchError((Object e) {
      appLog.add('Spotify', 'não deu para desligar o "repetir": ${_short(e)}');
    });
  }

  @override
  void dispose() {
    super.dispose();
    _http.close();
  }

  static String _short(Object e) {
    final t = e.toString().split('\n').first.trim();
    return t.length > 160 ? '${t.substring(0, 160)}…' : t;
  }
}

/// A renovação foi recusada (a pessoa tirou o acesso, ou trocou a senha).
class _Revoked implements Exception {
  const _Revoked(this.detail);
  final String detail;
  @override
  String toString() => detail;
}

/// Uma faixa da busca do Spotify.
class SpotifyTrack {
  const SpotifyTrack(this.uri, this.name, this.artists);
  final String uri;
  final String name;
  final List<String> artists;
}

List<SpotifyTrack> parseSpotifyTracks(Object? json) {
  final items =
      ((json as Map?)?['tracks'] as Map?)?['items'] as List? ?? const [];
  return [
    for (final it in items)
      if (it is Map && it['uri'] is String)
        SpotifyTrack(it['uri'] as String, it['name'] as String? ?? '', [
          for (final a in (it['artists'] as List? ?? const []))
            if (a is Map && a['name'] is String) a['name'] as String,
        ]),
  ];
}

/// A faixa que mais parece a música: mesmo nome e artista, senão mesmo
/// artista, senão a primeira da busca.
SpotifyTrack? _best(List<SpotifyTrack> items, Song song) {
  if (items.isEmpty) return null;
  final t = titleKey(song.title);
  final a = artistKey(song.artist);
  final hasArtist = song.artist != Song.unknownArtist && a.isNotEmpty;
  bool sameArtist(SpotifyTrack x) => x.artists.any((n) {
    final k = artistKey(n);
    return k.isNotEmpty && (k == a || a.contains(k) || k.contains(a));
  });
  bool similarTitle(SpotifyTrack x) {
    final k = titleKey(x.name);
    return k.isNotEmpty && t.isNotEmpty && (k.contains(t) || t.contains(k));
  }

  // Nunca "a primeira que vier": melhor avisar que não achou do que tocar
  // outra música.
  for (final ok in <bool Function(SpotifyTrack)>[
    (x) => titleKey(x.name) == t && sameArtist(x),
    (x) => similarTitle(x) && sameArtist(x),
    if (!hasArtist) (x) => titleKey(x.name) == t,
  ]) {
    for (final x in items) {
      if (ok(x)) return x;
    }
  }
  return null;
}

String? pickSpotifyTrack(List<SpotifyTrack> items, Song song) =>
    _best(items, song)?.uri;
