import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../models/song.dart';

/// O que um resultado do YouTube Music é.
enum MusicKind { song, video, album, artist, playlist }

/// Um item do YouTube Music: música, clipe, álbum, artista ou playlist.
class MusicItem {
  const MusicItem({
    required this.kind,
    required this.title,
    this.subtitle = '',
    this.thumbnail,
    this.browseId,
    this.song,
    this.playlistId,
  });

  final MusicKind kind;
  final String title;

  /// A linha de baixo, como o YouTube Music mostra ("Álbum • 2019").
  final String subtitle;
  final String? thumbnail;

  /// Para abrir álbum, artista ou playlist.
  final String? browseId;

  /// Para tocar (músicas e clipes).
  final Song? song;

  /// A playlist com as faixas (de um álbum), para o plano B ao abrir.
  final String? playlistId;

  bool get playable => song != null;
}

/// Uma prateleira com título ("Músicas", "Álbuns"...). O título vem do
/// YouTube Music já no idioma pedido.
class MusicSection {
  const MusicSection(this.title, this.items);
  final String title;
  final List<MusicItem> items;

  List<Song> get songs => [
    for (final i in items)
      if (i.song != null) i.song!,
  ];
}

/// Uma busca: o melhor resultado e as prateleiras.
class MusicSearch {
  const MusicSearch({this.top, this.sections = const []});
  final MusicItem? top;
  final List<MusicSection> sections;

  List<MusicItem> get items => [for (final s in sections) ...s.items];
  bool get isEmpty => top == null && items.isEmpty;
}

/// Uma página de álbum, playlist ou artista.
class MusicPage {
  const MusicPage({
    required this.title,
    this.subtitle = '',
    this.thumbnail,
    this.songs = const [],
    this.sections = const [],
  });
  final String title;
  final String subtitle;
  final String? thumbnail;

  /// As faixas (álbum, playlist) ou as mais tocadas (artista).
  final List<Song> songs;

  /// O resto: álbuns, singles, clipes, artistas parecidos...
  final List<MusicSection> sections;
}

/// Filtros da busca do YouTube Music (os mesmos códigos que o site usa).
enum MusicFilter {
  songs('EgWKAQIIAWoKEAkQBRAKEAMQBA%3D%3D'),
  videos('EgWKAQIQAWoKEAkQChAFEAMQBA%3D%3D'),
  albums('EgWKAQIYAWoKEAkQChAFEAMQBA%3D%3D'),
  artists('EgWKAQIgAWoKEAkQChAFEAMQBA%3D%3D'),
  playlists('EgeKAQQoAEABagoQAxAEEAoQCRAF');

  const MusicFilter(this.params);
  final String params;
}

class YtMusicException implements Exception {
  YtMusicException(this.message);
  final String message;
  @override
  String toString() => 'YtMusicException: $message';
}

/// Conversa com o YouTube Music do jeito que o site music.youtube.com faz
/// (a API interna "InnerTube", sem conta). É o que deixa a busca achar
/// músicas, álbuns e artistas em vez de vídeos soltos.
class YtMusicApi {
  YtMusicApi({http.Client? client, this.hl = 'pt', this.gl = 'BR'})
    : _http = client ?? http.Client();

  final http.Client _http;

  /// Idioma dos títulos ("Músicas", "Álbuns"...) e país dos resultados.
  String hl;
  String gl;

  static const _base = 'https://music.youtube.com/youtubei/v1';
  static const _clientVersion = '1.20260213.01.00';
  static const _userAgent =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64; rv:140.0) '
      'Gecko/20100101 Firefox/140.0';

  Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, Object?> body,
  ) async {
    final res = await _http
        .post(
          Uri.parse('$_base/$endpoint?prettyPrint=false'),
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'User-Agent': _userAgent,
            'Origin': 'https://music.youtube.com',
            'Referer': 'https://music.youtube.com/',
            'X-Origin': 'https://music.youtube.com',
            'X-YouTube-Client-Name': '67',
            'X-YouTube-Client-Version': _clientVersion,
          },
          body: jsonEncode({
            'context': {
              'client': {
                'clientName': 'WEB_REMIX',
                'clientVersion': _clientVersion,
                'hl': hl,
                'gl': gl,
              },
            },
            ...body,
          }),
        )
        .timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) {
      throw YtMusicException('$endpoint respondeu ${res.statusCode}');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes));
    if (json is! Map<String, dynamic>) {
      throw YtMusicException('$endpoint mandou algo estranho');
    }
    return json;
  }

  /// Busca. Sem filtro vem tudo misturado, com o "melhor resultado".
  Future<MusicSearch> search(String query, {MusicFilter? filter}) async {
    final q = query.trim();
    if (q.isEmpty) return const MusicSearch();
    final json = await _post('search', {'query': q, 'params': ?filter?.params});
    return parseSearch(json);
  }

  /// Só as músicas de uma busca (sem clipes, ao vivo ou covers soltos).
  Future<List<Song>> searchSongs(String query) async => [
    for (final i in (await search(query, filter: MusicFilter.songs)).items)
      if (i.kind == MusicKind.song) i.song!,
  ];

  /// Álbum, playlist ou artista.
  ///
  /// Se um álbum vier sem faixas, abrimos a playlist dele ([playlistId], ou a
  /// que aparecer na resposta): todo álbum tem uma (OLAK5uy_...).
  Future<MusicPage> browse(String browseId, {String? playlistId}) async {
    final json = await _post('browse', {'browseId': browseId});
    final page = parsePage(json);
    if (page.songs.isNotEmpty) return page;
    final pid = playlistId ?? albumPlaylistId(json);
    if (pid == null) return page;
    final list = parsePage(
      await _post('browse', {
        'browseId': pid.startsWith('VL') ? pid : 'VL$pid',
      }),
    );
    return MusicPage(
      title: page.title.isNotEmpty ? page.title : list.title,
      subtitle: page.subtitle.isNotEmpty ? page.subtitle : list.subtitle,
      thumbnail: page.thumbnail ?? list.thumbnail,
      songs: list.songs,
      sections: page.sections,
    );
  }

  /// A resposta crua (para o teste ao vivo mostrar o formato).
  @visibleForTesting
  Future<Map<String, dynamic>> raw(
    String endpoint,
    Map<String, Object?> body,
  ) => _post(endpoint, body);

  /// O "rádio" de uma música: as próximas que o YouTube Music tocaria.
  Future<List<Song>> radio(String videoId) async {
    final json = await _post('next', {
      'videoId': videoId,
      'playlistId': 'RDAMVM$videoId',
      'isAudioOnly': true,
    });
    return [
      for (final s in parseQueue(json))
        if (s.videoId != videoId) s,
    ];
  }

  /// As duas versões de uma música: o áudio oficial e o clipe.
  Future<SongVersions?> versions(String videoId) async =>
      parseVersions(await _post('next', {'videoId': videoId}), videoId);

  void close() => _http.close();
}

/// A versão em áudio (a gravação de estúdio) e a do clipe de uma música.
class SongVersions {
  const SongVersions({this.audio, this.video});
  final Song? audio;
  final Song? video;

  bool get hasBoth => audio != null && video != null;
  bool isVideo(Song s) => video != null && s.videoId == video!.videoId;
}

// ---------------------------------------------------------------------------
// Leitura das respostas. Em vez de seguir um caminho fixo (que o YouTube muda
// de vez em quando), procuramos os blocos conhecidos em qualquer lugar.

typedef JsonMap = Map<String, dynamic>;

Object? _at(Object? j, List<Object> path) {
  var cur = j;
  for (final k in path) {
    if (k is String && cur is Map) {
      cur = cur[k];
    } else if (k is int && cur is List) {
      if (k < 0 ? -k > cur.length : k >= cur.length) return null;
      cur = cur[k < 0 ? cur.length + k : k];
    } else {
      return null;
    }
  }
  return cur;
}

List<JsonMap> _runs(Object? text) => [
  for (final r in (_at(text, ['runs']) as List? ?? const []))
    if (r is Map<String, dynamic>) r,
];

String _join(Object? text) {
  final simple = _at(text, ['simpleText']);
  if (simple is String) return simple;
  return _runs(text).map((r) => r['text'] ?? '').join();
}

String? _pageType(Object? endpoint) => _at(endpoint, [
  'browseEndpoint',
  'browseEndpointContextSupportedConfigs',
  'browseEndpointContextMusicConfig',
  'pageType',
]) as String?;

String? _videoType(Object? endpoint) =>
    (_at(endpoint, [
              'watchEndpoint',
              'watchEndpointMusicSupportedConfigs',
              'watchEndpointMusicConfig',
              'musicVideoType',
            ]) ??
            _at(endpoint, [
              'watchPlaylistEndpoint',
              'watchEndpointMusicSupportedConfigs',
              'watchEndpointMusicConfig',
              'musicVideoType',
            ]))
        as String?;

/// A maior imagem de uma lista de miniaturas, pedida num tamanho bom.
String? bigThumbnail(Object? thumbs) {
  final list = thumbs is List ? thumbs : null;
  if (list == null || list.isEmpty) return null;
  final url = _at(list.last, ['url']) as String?;
  if (url == null) return null;
  final fixed = url.startsWith('//') ? 'https:$url' : url;
  // As capas do Google aceitam pedir o tamanho no fim do endereço.
  if (fixed.contains('googleusercontent.com') || fixed.contains('ggpht.com')) {
    return fixed
        .replaceFirst(RegExp(r'=w\d+-h\d+'), '=w544-h544')
        .replaceFirst(RegExp(r'=s\d+'), '=s544');
  }
  return fixed;
}

String? _thumbOf(Object? renderer) => bigThumbnail(
  _at(renderer, ['musicThumbnailRenderer', 'thumbnail', 'thumbnails']) ??
      _at(renderer, [
        'croppedSquareThumbnailRenderer',
        'thumbnail',
        'thumbnails',
      ]) ??
      _at(renderer, ['thumbnails']),
);

final _durationRe = RegExp(r'^\d{1,2}(:\d{2}){1,2}$');

Duration? parseDuration(String? s) {
  final t = s?.trim() ?? '';
  if (!_durationRe.hasMatch(t)) return null;
  var secs = 0;
  for (final part in t.split(':')) {
    secs = secs * 60 + int.parse(part);
  }
  return Duration(seconds: secs);
}

/// Etiquetas que o YouTube Music põe antes das informações na busca sem
/// filtro ("Música • Artista • 3:45").
const _labels = {
  'song',
  'video',
  'album',
  'single',
  'ep',
  'artist',
  'playlist',
  'episode',
  'música',
  'musica',
  'vídeo',
  'álbum',
  'artista',
  'episódio',
  'perfil',
  'profile',
  'podcast',
  '曲',
  '動画',
  'アルバム',
  'シングル',
  'アーティスト',
  'プレイリスト',
};

bool _isLabel(String s) => _labels.contains(s.trim().toLowerCase());

/// As informações de uma linha, separadas pelos "•".
class _Info {
  _Info(List<JsonMap> runs) {
    var group = <JsonMap>[];
    for (final r in runs) {
      final t = (r['text'] as String? ?? '');
      if (t.trim() == '•') {
        if (group.isNotEmpty) groups.add(group);
        group = [];
      } else {
        group.add(r);
      }
    }
    if (group.isNotEmpty) groups.add(group);
    for (final r in runs) {
      final nav = r['navigationEndpoint'];
      final type = _pageType(nav);
      final id = _at(nav, ['browseEndpoint', 'browseId']) as String?;
      if (type == 'MUSIC_PAGE_TYPE_ARTIST' ||
          type == 'MUSIC_PAGE_TYPE_USER_CHANNEL' ||
          (type == null && id != null && id.startsWith('UC'))) {
        artists.add(r['text'] as String? ?? '');
      } else if (type == 'MUSIC_PAGE_TYPE_ALBUM') {
        album = r['text'] as String?;
      } else if (type == 'MUSIC_PAGE_TYPE_PODCAST_SHOW_DETAIL_PAGE') {
        podcast = true;
      }
    }
  }

  final groups = <List<JsonMap>>[];
  final artists = <String>[];
  String? album;
  bool podcast = false;

  List<String> get texts =>
      [for (final g in groups) g.map((r) => r['text'] ?? '').join().trim()]
        ..removeWhere((t) => t.isEmpty);

  /// Sem a etiqueta do começo.
  List<String> get details {
    final t = texts;
    if (t.isNotEmpty && _isLabel(t.first)) t.removeAt(0);
    return t;
  }

  Duration? get duration {
    for (final t in texts.reversed) {
      final d = parseDuration(t);
      if (d != null) return d;
    }
    return null;
  }

  /// O artista: os links de artista, ou o primeiro pedaço que não é
  /// etiqueta, duração, álbum nem contagem.
  String? get artist {
    if (artists.isNotEmpty) return artists.join(', ');
    for (final t in details) {
      if (parseDuration(t) != null || t == album) continue;
      // "1,2 mi de visualizações", ano...
      if (RegExp(r'^\d').hasMatch(t)) continue;
      return t;
    }
    return null;
  }

  String get subtitle => details.join(' • ');
}

MusicKind? _kindOfBrowse(String? pageType) => switch (pageType) {
  'MUSIC_PAGE_TYPE_ALBUM' || 'MUSIC_PAGE_TYPE_AUDIOBOOK' => MusicKind.album,
  'MUSIC_PAGE_TYPE_ARTIST' ||
  'MUSIC_PAGE_TYPE_LIBRARY_ARTIST' => MusicKind.artist,
  'MUSIC_PAGE_TYPE_PLAYLIST' => MusicKind.playlist,
  _ => null,
};

MusicKind _kindOfVideo(String? videoType) => switch (videoType) {
  'MUSIC_VIDEO_TYPE_OMV' || 'MUSIC_VIDEO_TYPE_UGC' => MusicKind.video,
  _ => MusicKind.song,
};

MusicItem? _item({
  required String title,
  required Object? navigation,
  required String? videoId,
  required String? videoType,
  required _Info info,
  required String? thumbnail,
  Duration? duration,
  String? fallbackArtist,
  String? fallbackThumbnail,
  String? playlistId,
}) {
  if (title.isEmpty || info.podcast) return null;
  final browseId = _at(navigation, ['browseEndpoint', 'browseId']) as String?;
  if (browseId != null && videoId == null) {
    final kind = _kindOfBrowse(_pageType(navigation));
    if (kind == null) return null; // podcast, perfil, episódio...
    return MusicItem(
      kind: kind,
      title: title,
      subtitle: info.subtitle,
      thumbnail: thumbnail,
      browseId: browseId,
      playlistId: playlistId,
    );
  }
  if (videoId == null) return null;
  final artist = info.artist ?? fallbackArtist ?? Song.unknownArtist;
  return MusicItem(
    kind: _kindOfVideo(videoType),
    title: title,
    subtitle: info.subtitle.isEmpty ? artist : info.subtitle,
    thumbnail: thumbnail ?? fallbackThumbnail,
    song: Song.online(
      videoId: videoId,
      title: title,
      artist: artist,
      thumbnail: thumbnail ?? fallbackThumbnail,
      duration: duration ?? info.duration,
    ),
  );
}

/// Uma linha de lista (busca, faixas de álbum, músicas do artista).
MusicItem? parseListItem(
  JsonMap r, {
  String? fallbackArtist,
  String? fallbackThumbnail,
}) {
  final flex = [
    for (final c in (r['flexColumns'] as List? ?? const []))
      _at(c, ['musicResponsiveListItemFlexColumnRenderer', 'text']),
  ];
  if (flex.isEmpty) return null;
  final first = _runs(flex.first);
  final title = first.map((x) => x['text'] ?? '').join().trim();
  final play = _at(r, [
    'overlay',
    'musicItemThumbnailOverlayRenderer',
    'content',
    'musicPlayButtonRenderer',
    'playNavigationEndpoint',
  ]);
  final titleNav = first.isEmpty ? null : first.first['navigationEndpoint'];
  final nav = r['navigationEndpoint'];
  final videoId =
      (_at(r, ['playlistItemData', 'videoId']) ??
              _at(titleNav, ['watchEndpoint', 'videoId']) ??
              _at(play, ['watchEndpoint', 'videoId']) ??
              _at(nav, ['watchEndpoint', 'videoId']))
          as String?;
  // Cada coluna é uma informação (artista, álbum...); em playlists elas vêm
  // separadas, sem o "•" no meio, então colocamos um entre elas.
  final info = _Info([
    for (final (i, t)
        in flex.skip(1).where((t) => _runs(t).isNotEmpty).indexed) ...[
      if (i > 0) const {'text': ' • '},
      ..._runs(t),
    ],
  ]);
  final fixed = _at(r, [
    'fixedColumns',
    0,
    'musicResponsiveListItemFixedColumnRenderer',
    'text',
  ]);
  return _item(
    title: title,
    navigation: nav,
    videoId: videoId,
    videoType: _videoType(play) ?? _videoType(titleNav) ?? _videoType(nav),
    info: info,
    thumbnail: _thumbOf(r['thumbnail']),
    duration: parseDuration(_join(fixed)),
    fallbackArtist: fallbackArtist,
    fallbackThumbnail: fallbackThumbnail,
    playlistId: _playlistOf(play),
  );
}

String? _playlistOf(Object? endpoint) =>
    _at(endpoint, ['watchPlaylistEndpoint', 'playlistId']) as String?;

/// A playlist de um álbum que aparece em qualquer lugar da resposta.
String? albumPlaylistId(Object? json) {
  String? out;
  _walk(json, (m) {
    final id = _playlistOf(m) ?? m['audioPlaylistId'];
    if (out == null && id is String && id.startsWith('OLAK')) out = id;
    return out != null;
  });
  return out;
}

/// Um cartão com foto grande (álbuns e singles do artista, sugestões).
MusicItem? parseCard(JsonMap r) {
  final nav = r['navigationEndpoint'];
  final info = _Info(_runs(r['subtitle']));
  final videoId =
      (_at(nav, ['watchEndpoint', 'videoId']) ??
              _at(r, [
                'thumbnailOverlay',
                'musicItemThumbnailOverlayRenderer',
                'content',
                'musicPlayButtonRenderer',
                'playNavigationEndpoint',
                'watchEndpoint',
                'videoId',
              ]))
          as String?;
  return _item(
    title: _join(r['title']).trim(),
    navigation: nav,
    videoId: _at(nav, ['browseEndpoint']) != null ? null : videoId,
    videoType: _videoType(nav),
    info: info,
    thumbnail: _thumbOf(r['thumbnailRenderer']),
    playlistId: _playlistOf(
      _at(r, [
        'thumbnailOverlay',
        'musicItemThumbnailOverlayRenderer',
        'content',
        'musicPlayButtonRenderer',
        'playNavigationEndpoint',
      ]),
    ),
  );
}

/// O "melhor resultado" da busca sem filtro.
MusicItem? parseTopCard(JsonMap r) {
  final titleRuns = _runs(r['title']);
  final nav =
      (titleRuns.isEmpty ? null : titleRuns.first['navigationEndpoint']) ??
      r['onTap'];
  return _item(
    title: _join(r['title']).trim(),
    navigation: nav,
    videoId: _at(nav, ['watchEndpoint', 'videoId']) as String?,
    videoType: _videoType(nav),
    info: _Info(_runs(r['subtitle'])),
    thumbnail: _thumbOf(r['thumbnail']),
  );
}

/// Uma música da fila do rádio.
Song? parseQueueItem(JsonMap r) {
  final videoId = r['videoId'] as String?;
  final title = _join(r['title']).trim();
  if (videoId == null || title.isEmpty) return null;
  final info = _Info(_runs(r['longBylineText']));
  return Song.online(
    videoId: videoId,
    title: title,
    artist: info.artist ?? Song.unknownArtist,
    thumbnail: bigThumbnail(_at(r, ['thumbnail', 'thumbnails'])),
    duration: parseDuration(_join(r['lengthText'])),
  );
}

/// Visita o JSON na ordem, chamando [visit] em cada mapa. Se [visit]
/// devolver true, não entra dentro dele.
void _walk(Object? j, bool Function(JsonMap m) visit) {
  if (j is Map<String, dynamic>) {
    if (visit(j)) return;
    for (final v in j.values) {
      _walk(v, visit);
    }
  } else if (j is List) {
    for (final v in j) {
      _walk(v, visit);
    }
  }
}

/// As prateleiras de qualquer resposta (busca, álbum, artista, playlist).
/// [fallbackArtist] e [fallbackThumbnail] servem para as faixas de álbum,
/// que não repetem o artista nem a capa em cada linha.
({MusicItem? top, List<MusicSection> sections}) _sections(
  Object? json, {
  String? fallbackArtist,
  String? fallbackThumbnail,
}) {
  MusicItem? top;
  final sections = <MusicSection>[];

  List<MusicItem> items(Object? contents) {
    final out = <MusicItem>[];
    _walk(contents, (m) {
      final list = m['musicResponsiveListItemRenderer'];
      final card = m['musicTwoRowItemRenderer'];
      MusicItem? it;
      if (list is Map<String, dynamic>) {
        it = parseListItem(
          list,
          fallbackArtist: fallbackArtist,
          fallbackThumbnail: fallbackThumbnail,
        );
      } else if (card is Map<String, dynamic>) {
        it = parseCard(card);
      } else {
        return false;
      }
      if (it != null) out.add(it);
      return true;
    });
    return out;
  }

  // Linhas soltas (cada uma no seu itemSectionRenderer, como a busca às vezes
  // vem): juntamos as vizinhas do mesmo tipo numa prateleira sem título.
  List<MusicItem>? loose;
  MusicKind? looseKind;

  _walk(json, (m) {
    final itemSection = m['itemSectionRenderer'];
    if (itemSection is Map<String, dynamic>) {
      final contents = itemSection['contents'];
      if (contents is! List ||
          !contents.any(
            (c) => c is Map && c.containsKey('musicResponsiveListItemRenderer'),
          )) {
        return false;
      }
      for (final it in items(contents)) {
        final current = loose;
        if (current != null &&
            looseKind == it.kind &&
            identical(sections.last.items, current)) {
          current.add(it);
        } else {
          final list = loose = [it];
          looseKind = it.kind;
          sections.add(MusicSection('', list));
        }
      }
      return true;
    }
    final shelf =
        m['musicShelfRenderer'] ??
        m['musicPlaylistShelfRenderer'] ??
        m['gridRenderer'];
    final carousel = m['musicCarouselShelfRenderer'];
    final card = m['musicCardShelfRenderer'];
    if (card is Map<String, dynamic>) {
      top ??= parseTopCard(card);
      final more = items(card['contents']);
      if (more.isNotEmpty) sections.add(MusicSection('', more));
      return true;
    }
    if (shelf is Map<String, dynamic>) {
      final title = _join(
        shelf['title'] ?? _at(shelf, ['header', 'gridHeaderRenderer', 'title']),
      );
      final list = items(shelf['contents'] ?? shelf['items']);
      if (list.isNotEmpty) sections.add(MusicSection(title, list));
      return true;
    }
    if (carousel is Map<String, dynamic>) {
      final title = _join(
        _at(carousel, [
          'header',
          'musicCarouselShelfBasicHeaderRenderer',
          'title',
        ]),
      );
      final list = items(carousel['contents']);
      if (list.isNotEmpty) sections.add(MusicSection(title, list));
      return true;
    }
    return false;
  });
  return (top: top, sections: sections);
}

MusicSearch parseSearch(Object? json) {
  final r = _sections(json);
  return MusicSearch(top: r.top, sections: r.sections);
}

/// Cabeçalho de álbum, playlist ou artista: título, linha de baixo, capa e
/// artista (para as faixas que não repetem o nome).
({String title, String subtitle, String? thumbnail, String? artist})? _header(
  Object? json,
) {
  ({String title, String subtitle, String? thumbnail, String? artist})? out;
  _walk(json, (m) {
    if (out != null) return true;
    for (final key in const [
      'musicResponsiveHeaderRenderer',
      'musicImmersiveHeaderRenderer',
      'musicVisualHeaderRenderer',
      'musicDetailHeaderRenderer',
    ]) {
      final h = m[key];
      if (h is! Map<String, dynamic>) continue;
      final strap = _Info(_runs(h['straplineTextOne']));
      final sub = _Info(_runs(h['subtitle']));
      final artist =
          (strap.artists.isNotEmpty ? strap.artists.join(', ') : null) ??
          (_join(h['straplineTextOne']).trim().isEmpty
              ? null
              : _join(h['straplineTextOne']).trim()) ??
          (sub.artists.isNotEmpty ? sub.artists.join(', ') : null);
      out = (
        title: _join(h['title']).trim(),
        subtitle: [
          ?artist,
          ...sub.details.where((t) => t != artist),
        ].join(' • '),
        thumbnail:
            _thumbOf(h['thumbnail']) ??
            _thumbOf(h['foregroundThumbnail']) ??
            _thumbOf(_at(h, ['thumbnail', 'musicThumbnailRenderer'])),
        artist: artist,
      );
      return true;
    }
    return false;
  });
  return out;
}

MusicPage parsePage(Object? json) {
  final h = _header(json);
  final r = _sections(
    json,
    fallbackArtist: h?.artist ?? h?.title,
    fallbackThumbnail: h?.thumbnail,
  );
  final songs = <Song>[];
  final rest = <MusicSection>[];
  for (final s in r.sections) {
    // A primeira lista de músicas são as faixas (ou as mais tocadas).
    final playable = s.items.where((i) => i.kind == MusicKind.song).length;
    if (songs.isEmpty && playable > 0 && playable >= s.items.length / 2) {
      songs.addAll(s.songs);
    } else {
      rest.add(s);
    }
  }
  return MusicPage(
    title: h?.title ?? '',
    subtitle: h?.subtitle ?? '',
    thumbnail: h?.thumbnail,
    songs: songs,
    sections: rest,
  );
}

/// As músicas da fila de "a seguir" (rádio).
List<Song> parseQueue(Object? json) {
  final out = <Song>[];
  final seen = <String>{};
  _walk(json, (m) {
    // Num par áudio/clipe, só a versão principal entra na fila.
    final wrapped = _at(m, [
      'playlistPanelVideoWrapperRenderer',
      'primaryRenderer',
      'playlistPanelVideoRenderer',
    ]);
    if (wrapped is JsonMap) {
      final s = parseQueueItem(wrapped);
      if (s != null && seen.add(s.id)) out.add(s);
      return true;
    }
    final r = m['playlistPanelVideoRenderer'];
    if (r is! Map<String, dynamic>) return false;
    final s = parseQueueItem(r);
    if (s != null && seen.add(s.id)) out.add(s);
    return true;
  });
  return out;
}

bool _isVideoItem(JsonMap r) =>
    _kindOfVideo(_videoType(r['navigationEndpoint'])) == MusicKind.video;

/// Acha [videoId] na fila do "a seguir" e o par dele (áudio ↔ clipe).
SongVersions? parseVersions(Object? json, String videoId) {
  SongVersions? out;
  _walk(json, (m) {
    if (out != null) return true;
    final w = m['playlistPanelVideoWrapperRenderer'];
    final List<JsonMap> group;
    if (w is JsonMap) {
      group = [
        ?(_at(w, ['primaryRenderer', 'playlistPanelVideoRenderer'])
            as JsonMap?),
        for (final c in (w['counterpart'] as List? ?? const []))
          ?(_at(c, ['counterpartRenderer', 'playlistPanelVideoRenderer'])
              as JsonMap?),
      ];
    } else if (m['playlistPanelVideoRenderer'] is JsonMap) {
      group = [m['playlistPanelVideoRenderer'] as JsonMap];
    } else {
      return false;
    }
    if (!group.any((r) => r['videoId'] == videoId)) return true;
    Song? audio, video;
    for (final r in group) {
      final s = parseQueueItem(r);
      if (s == null) continue;
      if (_isVideoItem(r)) {
        video ??= s;
      } else {
        audio ??= s;
      }
    }
    out = SongVersions(audio: audio, video: video);
    return true;
  });
  return out;
}
