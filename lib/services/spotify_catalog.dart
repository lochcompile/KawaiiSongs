import '../models/song.dart';
import 'app_log.dart';
import 'online_music.dart';
import 'spotify_remote.dart';

typedef SpotifyJson = Map<String, dynamic>;

/// O catálogo do Spotify (busca, álbuns, artistas, playlists) no formato das
/// telas do app. As músicas guardam o endereço do Spotify ("spotify:track:...")
/// e tocam pelo app do Spotify.
class SpotifyCatalog implements OnlineMusic {
  SpotifyCatalog(this._remote);
  final SpotifyRemote _remote;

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

  Future<SpotifyJson> _searchJson(String q, String type) => _remote.webGet(
    '/v1/search',
    {'q': q, 'type': type, 'limit': '10', 'market': 'from_token'},
  );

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

  /// Músicas do mesmo artista (o Spotify não deixa apps novos usarem as
  /// recomendações dele).
  @override
  Future<List<Song>> related(String songId) async {
    if (!songId.startsWith('spotify:track:')) return const [];
    final track = await _remote.webGet('/v1/tracks/${songId.split(':').last}', {
      'market': 'from_token',
    });
    final artist = ((track['artists'] as List?)?.firstOrNull as Map?)?['name'];
    if (artist is! String) return const [];
    return [
      for (final s in _tracks(await _searchJson('artist:"$artist"', 'track')))
        if (s.videoId != songId) s,
    ];
  }

  @override
  void dispose() {}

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
        SpotifyJson top;
        try {
          top = await _remote.webGet('/v1/artists/$id/top-tracks', {
            'market': 'from_token',
          });
        } catch (e) {
          // Apps em modo de desenvolvimento podem não ter "top-tracks":
          // as músicas dele pela busca.
          final name = artist['name'] as String? ?? '';
          top = {
            'tracks':
                ((await _searchJson('artist:"$name"', 'track'))['tracks']
                    as Map?)?['items'] ??
                const [],
          };
        }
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
