import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../l10n/l10n.dart';
import '../models/song.dart';

/// Uma playlist da conta (ou as músicas curtidas).
class RemotePlaylist {
  const RemotePlaylist({
    required this.id,
    required this.title,
    required this.count,
    this.thumbnail,
    this.isLikes = false,
  });
  final String id;
  final String title;
  final int count;
  final String? thumbnail;
  final bool isLikes;
}

/// O canal da conta: nome, foto e a playlist de curtidas.
class YouTubeChannel {
  const YouTubeChannel({required this.title, this.photo, this.likesId});
  final String title;
  final String? photo;
  final String? likesId;
}

/// Erro da API do YouTube, já com uma mensagem para mostrar na tela.
class YouTubeApiException implements Exception {
  YouTubeApiException(this.message, {this.reason, this.args});

  /// Em português; também é a chave da tradução (veja [msg]).
  final String message;
  final String? reason;
  final Map<String, Object?>? args;

  Msg get msg => Msg(message, args);

  @override
  String toString() => msg.toString();
}

typedef TokenProvider = Future<String> Function({bool forceRefresh});

/// Lê playlists e curtidas da conta pela API oficial do YouTube (v3), só
/// leitura. Cada página de 50 itens gasta 1 unidade da cota diária
/// (10.000 por dia no plano grátis).
class YouTubeLibraryApi {
  YouTubeLibraryApi(this._token, {http.Client? client})
    : _client = client ?? http.Client();

  final TokenProvider _token;
  final http.Client _client;

  static const _base = 'https://www.googleapis.com/youtube/v3';

  /// No máximo isto de músicas por playlist (curtidas podem ter milhares).
  static const maxSongs = 1500;

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, String> query,
  ) async {
    final uri = Uri.parse('$_base/$path').replace(queryParameters: query);
    Future<http.Response> send(bool fresh) async => _client.get(
      uri,
      headers: {
        'Authorization': 'Bearer ${await _token(forceRefresh: fresh)}',
        'Accept': 'application/json',
      },
    );
    var r = await send(false);
    if (r.statusCode == 401) r = await send(true);
    final body = r.bodyBytes.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(utf8.decode(r.bodyBytes, allowMalformed: true))
              as Map<String, dynamic>;
    if (r.statusCode == 200) return body;
    final error = body['error'];
    String? reason;
    if (error is Map) {
      final first = (error['errors'] as List?)?.firstOrNull;
      if (first is Map) reason = first['reason'] as String?;
    }
    debugPrint('KawaiiSongs: YouTube $path -> ${r.statusCode} $reason');
    throw YouTubeApiException(
      switch (reason) {
        'quotaExceeded' || 'dailyLimitExceeded' || 'rateLimitExceeded' => 'O limite diário de importação do YouTube acabou. Tente de novo amanhã.',
        'youtubeSignupRequired' || 'channelNotFound' => 'Esta conta ainda não tem um canal no YouTube, então não tem playlists para trazer.',
        'accessNotConfigured' =>
          'A API do YouTube não está ligada no Google Cloud deste app.',
        'playlistNotFound' => 'Não achei esta playlist (ela foi apagada?).',
        _ when r.statusCode == 401 || r.statusCode == 403 =>
          'O Google não deixou ler esta conta. Tente sair e entrar de novo.',
        _ => 'O YouTube não respondeu direito (erro {code}).',
      },
      reason: reason,
      args: {'code': r.statusCode},
    );
  }

  static String? _thumb(Map? snippet) {
    final t = snippet?['thumbnails'] as Map?;
    if (t == null) return null;
    for (final k in ['high', 'medium', 'default']) {
      final url = (t[k] as Map?)?['url'];
      if (url is String) return url;
    }
    return null;
  }

  /// O canal da conta, ou null se a conta não tem canal.
  Future<YouTubeChannel?> myChannel() async {
    final j = await _get('channels', {
      'part': 'snippet,contentDetails',
      'mine': 'true',
    });
    final item = (j['items'] as List?)?.firstOrNull as Map?;
    if (item == null) return null;
    final snippet = item['snippet'] as Map?;
    return YouTubeChannel(
      title: snippet?['title'] as String? ?? 'Conta Google',
      photo: _thumb(snippet),
      likesId:
          ((item['contentDetails'] as Map?)?['relatedPlaylists']
                  as Map?)?['likes']
              as String?,
    );
  }

  /// As playlists da conta (as criadas no YouTube Music também aparecem).
  Future<List<RemotePlaylist>> myPlaylists() async {
    final out = <RemotePlaylist>[];
    String? page;
    do {
      final j = await _get('playlists', {
        'part': 'snippet,contentDetails',
        'mine': 'true',
        'maxResults': '50',
        'pageToken': ?page,
      });
      for (final item in (j['items'] as List? ?? const [])) {
        final snippet = item['snippet'] as Map?;
        out.add(
          RemotePlaylist(
            id: item['id'] as String,
            title: (snippet?['title'] as String? ?? 'Playlist').trim(),
            count: (item['contentDetails'] as Map?)?['itemCount'] as int? ?? 0,
            thumbnail: _thumb(snippet),
          ),
        );
      }
      page = j['nextPageToken'] as String?;
    } while (page != null && out.length < 500);
    return out;
  }

  /// As músicas de uma playlist, na ordem dela. Vídeos apagados ou
  /// privados ficam de fora.
  Future<List<Song>> playlistSongs(
    String playlistId, {
    void Function(int done)? onProgress,
  }) async {
    final found = <String, Song>{};
    String? page;
    do {
      final j = await _get('playlistItems', {
        'part': 'snippet',
        'playlistId': playlistId,
        'maxResults': '50',
        'pageToken': ?page,
      });
      for (final item in (j['items'] as List? ?? const [])) {
        final s = item['snippet'] as Map?;
        final id = (s?['resourceId'] as Map?)?['videoId'] as String?;
        final owner = s?['videoOwnerChannelTitle'] as String?;
        final title = s?['title'] as String?;
        // Sem dono = vídeo apagado ou privado.
        if (id == null || owner == null || title == null) continue;
        found.putIfAbsent(
          id,
          () => Song.online(
            videoId: id,
            title: cleanVideoTitle(title, owner),
            artist: cleanArtist(owner),
            thumbnail: _thumb(s),
          ),
        );
      }
      onProgress?.call(found.length);
      page = j['nextPageToken'] as String?;
    } while (page != null && found.length < maxSongs);
    return _withDurations(found.values.toList());
  }

  /// Busca a duração (ajuda a achar a letra certa), 50 de cada vez.
  Future<List<Song>> _withDurations(List<Song> songs) async {
    final durations = <String, Duration>{};
    for (var i = 0; i < songs.length; i += 50) {
      final ids = songs.skip(i).take(50).map((s) => s.videoId!).join(',');
      try {
        final j = await _get('videos', {'part': 'contentDetails', 'id': ids});
        for (final item in (j['items'] as List? ?? const [])) {
          final d = parseIsoDuration(
            (item['contentDetails'] as Map?)?['duration'] as String?,
          );
          if (d != null) durations[item['id'] as String] = d;
        }
      } on YouTubeApiException catch (e) {
        // Sem duração não é grave: a música toca do mesmo jeito.
        debugPrint('KawaiiSongs: sem durações ($e)');
        break;
      }
    }
    return [
      for (final s in songs)
        Song.online(
          videoId: s.videoId!,
          title: s.title,
          artist: s.artist,
          thumbnail: s.thumbnail,
          duration: durations[s.videoId!],
        ),
    ];
  }

  void dispose() => _client.close();
}

/// "PT3M25S" -> 3:25. Null se não entender.
Duration? parseIsoDuration(String? text) {
  if (text == null) return null;
  final m = RegExp(r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?)?$')
      .firstMatch(text);
  if (m == null) return null;
  int g(int i) => int.tryParse(m.group(i) ?? '') ?? 0;
  return Duration(days: g(1), hours: g(2), minutes: g(3), seconds: g(4));
}
