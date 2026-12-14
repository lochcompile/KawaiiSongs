import 'dart:math';

import '../models/song.dart';
import 'app_log.dart';
import 'online_music.dart';
import 'spotify_remote.dart';

typedef SpotifyJson = Map<String, dynamic>;

/// O catálogo do Spotify (busca, álbuns, artistas, playlists) no formato das
/// telas do app. As músicas guardam o endereço do Spotify ("spotify:track:...")
/// e tocam pelo app do Spotify.
class SpotifyCatalog implements OnlineMusic {
  SpotifyCatalog(this._remote, {Random? random}) : _random = random ?? Random();
  final SpotifyRemote _remote;
  final Random _random;

  @override
  Future<MusicSearch> searchMusic(String query, {MusicFilter? filter}) async {
    final type = switch (filter) {
      null => 'track,artist,album,playlist',
      MusicFilter.songs => 'track',
      MusicFilter.albums => 'album',
      MusicFilter.artists => 'artist',
      MusicFilter.playlists => 'playlist',
    };
    return parseSpotifySearch(await _searchJson(query, type), query);
  }

  @override
  Future<List<Song>> search(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    return _tracks(await _searchJson(q, 'track'));
  }

  Future<SpotifyJson> _searchJson(String q, String type, {int offset = 0}) =>
      _remote.webGet('/v1/search', {
        'q': q,
        'type': type,
        'limit': '10',
        if (offset > 0) 'offset': '$offset',
        'market': 'from_token',
      });

  static List<Song> _tracks(SpotifyJson json) => [
    for (final t in ((json['tracks'] as Map?)?['items'] as List? ?? const []))
      ?spotifySong(t),
  ];

  @override
  Future<String?> findArtist(String name) async {
    // "A, B" ou "A feat. B": a primeira.
    final first = name.split(RegExp(r',|&| feat\.? | ft\.? | x ')).first.trim();
    if (first.isEmpty || name == Song.unknownArtist) return null;
    final items = _items(
      await _searchJson(first, 'artist'),
      'artists',
      _artistItem,
    );
    final key = first.toLowerCase();
    final hit =
        items.where((a) => a.title.toLowerCase() == key).firstOrNull ??
        items.firstOrNull;
    appLog.add('Spotify', 'artista "$first": ${hit?.browseId ?? 'não achei'}');
    return hit?.browseId;
  }

  final _albums = <String, MusicItem?>{};

  @override
  Future<MusicItem?> albumOf(String songId) async {
    final id = songId.split(':').last;
    if (_albums.containsKey(id)) return _albums[id];
    final track = await _remote.webGet('/v1/tracks/$id', {
      'market': 'from_token',
    });
    final album = _albumItem(track['album']);
    appLog.add(
      'Spotify',
      'álbum da música $id: ${album?.browseId ?? 'não achei'}',
    );
    return _albums[id] = album;
  }

  /// Músicas do mesmo artista (o Spotify não deixa apps novos usarem as
  /// recomendações dele).
  /// Parecidas com [songId], para o rádio e o Descobrir. Mistura o artista
  /// (de uma página diferente a cada vez), quem canta junto e os estilos do
  /// artista, para não ficar sempre nas mesmas 10 músicas.
  @override
  Future<List<Song>> related(String songId) async {
    if (!songId.startsWith('spotify:track:')) return const [];
    final track = await _remote.webGet('/v1/tracks/${songId.split(':').last}', {
      'market': 'from_token',
    });
    final artists = [
      for (final a in (track['artists'] as List? ?? const []))
        if (a is Map && a['name'] is String)
          (id: a['id'] as String?, name: a['name'] as String),
    ];
    if (artists.isEmpty) return const [];
    final main = artists.first;
    final searches = <(String, int)>[
      ('artist:"${main.name}"', 0),
      ('artist:"${main.name}"', 10 + _random.nextInt(4) * 10),
      for (final a in artists.skip(1).take(2)) ('artist:"${a.name}"', 0),
    ];
    // Os estilos do artista (o Spotify nem sempre conta).
    if (main.id != null) {
      try {
        final info = await _remote.webGet('/v1/artists/${main.id}');
        final genres = [...?(info['genres'] as List?)?.whereType<String>()]
          ..shuffle(_random);
        for (final g in genres.take(2)) {
          searches.add(('genre:"$g"', _random.nextInt(5) * 10));
        }
      } catch (_) {}
    }
    final pages = await Future.wait([
      for (final (q, offset) in searches)
        _searchJson(
          q,
          'track',
          offset: offset,
        ).then(_tracks).catchError((Object _) => const <Song>[]),
    ]);
    // Intercala as listas: um pouco de cada, sem repetir.
    final seen = <String>{songId};
    final out = <Song>[];
    for (var i = 0; pages.any((p) => i < p.length); i++) {
      for (final p in pages) {
        if (i < p.length && seen.add(p[i].videoId!)) out.add(p[i]);
      }
    }
    return out;
  }

  @override
  void dispose() {}

  /// As mais ouvidas ({"tracks": [...]}). Apps em modo de desenvolvimento
  /// podem não ter "top-tracks": aí vêm da busca, pela popularidade.
  Future<SpotifyJson> _topTracks(String id, String name) async {
    try {
      return await _remote.webGet('/v1/artists/$id/top-tracks', {
        'market': 'from_token',
      });
    } catch (e) {
      appLog.add('Spotify', 'top-tracks indisponível; usando a busca');
      final items =
          [
            ...(((await _searchJson('artist:"$name"', 'track'))['tracks']
                        as Map?)?['items']
                    as List? ??
                const []),
          ]..sort(
            (a, b) => _pop(b).compareTo(_pop(a)), // mais popular primeiro
          );
      return {'tracks': items};
    }
  }

  static int _pop(Object? t) => t is Map && t['popularity'] is num
      ? (t['popularity'] as num).toInt()
      : -1;

  @override
  Future<ArtistPage> artist(String uri) async {
    final id = uri.split(':').last;
    final info = await _remote.webGet('/v1/artists/$id');
    final name = info['name'] as String? ?? '';
    final results = await Future.wait([
      _topTracks(id, name),
      for (final g in ReleaseGroup.values)
        _releasesJson(id, g, 0).then<Object?>(
          (j) => j,
          onError: (Object e) {
            appLog.add('Spotify', 'discografia (${g.apiName}): $e');
            return null;
          },
        ),
    ]);
    final releases = <ReleaseGroup, List<Release>>{};
    final more = <ReleaseGroup, bool>{};
    for (final (i, g) in ReleaseGroup.values.indexed) {
      final j = results[i + 1];
      if (j is! Map) continue;
      final (list, hasMore) = parseSpotifyReleases(j, g);
      if (list.isEmpty) continue;
      releases[g] = list;
      more[g] = hasMore;
    }
    return parseSpotifyArtistPage(
      info,
      results[0] as SpotifyJson,
      uri: uri,
      releases: releases,
      hasMore: more,
    );
  }

  Future<SpotifyJson> _releasesJson(String id, ReleaseGroup g, int offset) =>
      _remote.webGet('/v1/artists/$id/albums', {
        'include_groups': g.apiName,
        'limit': '10',
        'offset': '$offset',
        'market': 'from_token',
      });

  @override
  Future<(List<Release>, bool)> releases(
    String uri,
    ReleaseGroup group, {
    int offset = 0,
  }) async => parseSpotifyReleases(
    await _releasesJson(uri.split(':').last, group, offset),
    group,
  );

  @override
  Future<MusicPage> browse(String uri) async {
    final parts = uri.split(':');
    if (parts.length != 3) throw ArgumentError(uri);
    final (kind, id) = (parts[1], parts[2]);
    switch (kind) {
      case 'album':
        return parseSpotifyAlbum(
          await _remote.webGet('/v1/albums/$id', {'market': 'from_token'}),
        );
      case 'playlist':
        return parseSpotifyPlaylist(
          await _remote.webGet('/v1/playlists/$id', {'market': 'from_token'}),
        );
      case 'artist':
        final artist = await _remote.webGet('/v1/artists/$id');
        final top = await _topTracks(id, artist['name'] as String? ?? '');
        SpotifyJson? albums;
        try {
          albums = await _remote.webGet('/v1/artists/$id/albums', {
            'include_groups': 'album,single',
            'limit': '20',
            'market': 'from_token',
          });
        } catch (e) {
          appLog.add('Spotify', 'álbuns do artista: $e');
        }
        return parseSpotifyArtist(artist, top, albums);
    }
    throw ArgumentError(uri);
  }
}

String? _image(Object? images) {
  if (images is! List || images.isEmpty) return null;
  final first = images.first;
  return first is Map ? first['url'] as String? : null;
}

String _artists(Object? list) => [
  for (final a in (list as List? ?? const []))
    if (a is Map && a['name'] is String) a['name'] as String,
].join(', ');

Song? spotifySong(Object? t, {String? albumImage}) {
  if (t is! Map) return null;
  final uri = t['uri'] as String?;
  final name = t['name'] as String?;
  if (uri == null || name == null || !uri.startsWith('spotify:track:')) {
    return null;
  }
  final artist = _artists(t['artists']);
  return Song.online(
    videoId: uri,
    title: name,
    artist: artist.isEmpty ? Song.unknownArtist : artist,
    thumbnail: _image((t['album'] as Map?)?['images']) ?? albumImage,
    duration: t['duration_ms'] is num
        ? Duration(milliseconds: (t['duration_ms'] as num).toInt())
        : null,
  );
}

MusicItem? _songItem(Object? t) {
  final s = spotifySong(t);
  if (s == null) return null;
  final album = ((t as Map)['album'] as Map?)?['name'] as String?;
  return MusicItem(
    kind: MusicKind.song,
    title: s.title,
    subtitle: [s.artist, ?album].join(' • '),
    thumbnail: s.thumbnail,
    song: s,
  );
}

MusicItem? _albumItem(Object? a) {
  if (a is! Map || a['uri'] is! String) return null;
  final year = (a['release_date'] as String?)?.split('-').first;
  return MusicItem(
    kind: MusicKind.album,
    title: a['name'] as String? ?? '',
    subtitle: [
      _artists(a['artists']),
      ?year,
    ].where((x) => x.isNotEmpty).join(' • '),
    thumbnail: _image(a['images']),
    browseId: a['uri'] as String,
  );
}

MusicItem? _artistItem(Object? a) {
  if (a is! Map || a['uri'] is! String) return null;
  return MusicItem(
    kind: MusicKind.artist,
    title: a['name'] as String? ?? '',
    thumbnail: _image(a['images']),
    browseId: a['uri'] as String,
  );
}

MusicItem? _playlistItem(Object? p) {
  if (p is! Map || p['uri'] is! String) return null;
  return MusicItem(
    kind: MusicKind.playlist,
    title: p['name'] as String? ?? '',
    subtitle: ((p['owner'] as Map?)?['display_name'] as String?) ?? '',
    thumbnail: _image(p['images']),
    browseId: p['uri'] as String,
  );
}

List<MusicItem> _items(
  Object? json,
  String key,
  MusicItem? Function(Object?) f,
) => [
  for (final x
      in (((json as Map?)?[key] as Map?)?['items'] as List? ?? const []))
    ?f(x),
];

/// A busca do Spotify no formato da tela de busca (prateleiras por tipo).
MusicSearch parseSpotifySearch(Object? json, String query) {
  final songs = _items(json, 'tracks', _songItem);
  final artists = _items(json, 'artists', _artistItem);
  final albums = _items(json, 'albums', _albumItem);
  final playlists = _items(json, 'playlists', _playlistItem);
  // Melhor resultado: a artista com o nome buscado, senão a primeira música.
  final q = query.trim().toLowerCase();
  final top =
      artists.where((a) => a.title.toLowerCase() == q).firstOrNull ??
      songs.firstOrNull;
  return MusicSearch(
    top: top,
    sections: [
      for (final list in [songs, artists, albums, playlists])
        if (list.isNotEmpty) MusicSection('', list),
    ],
  );
}

MusicPage parseSpotifyAlbum(SpotifyJson a) {
  final cover = _image(a['images']);
  final year = (a['release_date'] as String?)?.split('-').first;
  return MusicPage(
    title: a['name'] as String? ?? '',
    subtitle: [
      _artists(a['artists']),
      ?year,
    ].where((x) => x.isNotEmpty).join(' • '),
    thumbnail: cover,
    songs: [
      for (final t in ((a['tracks'] as Map?)?['items'] as List? ?? const []))
        ?spotifySong(t, albumImage: cover),
    ],
  );
}

MusicPage parseSpotifyPlaylist(SpotifyJson p) {
  // As faixas vêm em "tracks" (ou "items", nas respostas mais novas).
  final list =
      ((p['tracks'] ?? p['items']) as Map?)?['items'] as List? ?? const [];
  return MusicPage(
    title: p['name'] as String? ?? '',
    subtitle: ((p['owner'] as Map?)?['display_name'] as String?) ?? '',
    thumbnail: _image(p['images']),
    songs: [
      for (final it in list)
        if (it is Map) ?spotifySong(it['track'] ?? it['item']),
    ],
  );
}

MusicPage parseSpotifyArtist(
  SpotifyJson artist,
  SpotifyJson top,
  SpotifyJson? albums,
) {
  final albumItems = _items({'albums': albums}, 'albums', _albumItem);
  return MusicPage(
    title: artist['name'] as String? ?? '',
    thumbnail: _image(artist['images']),
    songs: [
      for (final t in (top['tracks'] as List? ?? const [])) ?spotifySong(t),
    ],
    sections: [if (albumItems.isNotEmpty) MusicSection('', albumItems)],
  );
}

/// Uma página da discografia: os lançamentos (sem repetidos) e se há mais.
(List<Release>, bool) parseSpotifyReleases(
  Map<dynamic, dynamic> json,
  ReleaseGroup group,
) {
  final seen = <String>{};
  final list = <Release>[];
  for (final a in (json['items'] as List? ?? const [])) {
    final item = _albumItem(a);
    if (item == null) continue;
    final m = a as Map;
    // O Spotify repete o mesmo álbum (edições de países diferentes).
    if (!seen.add(item.title.toLowerCase())) continue;
    list.add(
      Release(
        item: item,
        group: group,
        year: (m['release_date'] as String?)?.split('-').first,
        tracks: (m['total_tracks'] as num?)?.toInt() ?? 0,
      ),
    );
  }
  return (list, json['next'] != null);
}

ArtistPage parseSpotifyArtistPage(
  SpotifyJson info,
  SpotifyJson top, {
  String? uri,
  Map<ReleaseGroup, List<Release>> releases = const {},
  Map<ReleaseGroup, bool> hasMore = const {},
}) {
  final popular = <Song>[];
  final popularity = <String, int>{};
  for (final t in (top['tracks'] as List? ?? const [])) {
    final s = spotifySong(t);
    if (s == null || popular.contains(s)) continue;
    popular.add(s);
    final pop = (t as Map)['popularity'];
    if (pop is num) popularity[s.videoId!] = pop.toInt();
  }
  final followers = (info['followers'] as Map?)?['total'];
  return ArtistPage(
    uri: uri ?? info['uri'] as String? ?? 'spotify:artist:${info['id']}',
    name: info['name'] as String? ?? '',
    image: _image(info['images']),
    followers: followers is num ? followers.toInt() : null,
    genres: [
      for (final g in (info['genres'] as List? ?? const []))
        if (g is String) g,
    ],
    popular: popular,
    popularity: popularity,
    releases: releases,
    hasMore: hasMore,
  );
}
