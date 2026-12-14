import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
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
  Future<bool> isInstalled();
  Future<void> connect(String clientId);
  Future<String> token(String clientId);
  Future<void> play(String uri);
  Future<void> pause();
  Future<void> resume();
  Future<void> seek(Duration to);
  Stream<RemoteState> states();
}

/// O kit oficial de verdade (Spotify App Remote + login do Spotify).
class SdkSpotifyBridge implements SpotifyBridge {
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
    super.clock,
  }) : _bridge = bridge ?? SdkSpotifyBridge(),
       _http = client ?? http.Client();

  final String Function() _clientId;
  final SpotifyBridge _bridge;
  final http.Client _http;
  bool _connected = false;
  String? _token;
  Stream<RemoteState>? _states;

  /// Já achadas: nome+artista → endereço no Spotify.
  final Map<String, String> _found = {};

  @override
  String get name => 'Spotify';

  @override
  Stream<RemoteState> get states => _states ??= _bridge.states();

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

  @override
  Future<void> play(Song song) async {
    final id = _id();
    await _connect(id);
    appLog.add('Spotify', 'pedido: ${song.title} — ${song.artist}');
    final uri = await find(song, id);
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
    } catch (e) {
      appLog.add('Spotify', 'erro ao tocar: ${_short(e)}; tentando de novo');
      // A conexão pode ter caído (o Spotify foi fechado): tenta mais uma vez.
      _connected = false;
      try {
        await _connect(id);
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
  }

  /// Entrou no Spotify nesta abertura do app.
  bool get loggedIn => _token != null;

  /// Nome da conta conectada (depois do [login]).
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
    _token = await _getToken(id);
    final me = await webGet('/v1/me');
    _account = (me['display_name'] as String?)?.trim().isNotEmpty == true
        ? me['display_name'] as String
        : (me['id'] as String? ?? 'Spotify');
    _product = me['product'] as String?;
    appLog.add(
      'Spotify',
      'entrou: $_account, conta ${_product ?? 'desconhecida'}'
          '${me['country'] == null ? '' : ', país ${me['country']}'}',
    );
    return _account!;
  }

  /// Pergunta à API oficial do Spotify (com o login da pessoa).
  Future<Map<String, dynamic>> webGet(
    String path, [
    Map<String, String>? query,
  ]) async {
    final id = _id();
    for (var attempt = 0; attempt < 2; attempt++) {
      final token = _token ??= await _getToken(id);
      final res = await _http
          .get(
            Uri.https('api.spotify.com', path, query),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode == 401) {
        _token = null; // venceu (dura 1 hora): pede outro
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
  Future<void> seek(Duration to) => _bridge.seek(to);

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
