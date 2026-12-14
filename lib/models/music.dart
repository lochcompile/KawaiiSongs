import 'song.dart';

/// O que um resultado do catálogo (Spotify) é.
enum MusicKind { song, album, artist, playlist }

/// Um item do catálogo: música, álbum, artista ou playlist.
class MusicItem {
  const MusicItem({
    required this.kind,
    required this.title,
    this.subtitle = '',
    this.thumbnail,
    this.browseId,
    this.song,
  });

  final MusicKind kind;
  final String title;

  /// A linha de baixo ("Artista • 2019").
  final String subtitle;
  final String? thumbnail;

  /// Para abrir álbum, artista ou playlist.
  final String? browseId;

  /// Para tocar (músicas).
  final Song? song;

  bool get playable => song != null;
}

/// Uma prateleira com título ("Músicas", "Álbuns"...); vazio = a tela põe
/// o nome pelo tipo dos itens.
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

  /// O resto: álbuns, singles...
  final List<MusicSection> sections;
}

/// Filtros da busca.
enum MusicFilter { songs, albums, artists, playlists }

/// Os grupos da discografia, como no Spotify.
enum ReleaseGroup {
  album('album'),
  single('single'),
  compilation('compilation'),
  appearsOn('appears_on');

  const ReleaseGroup(this.apiName);

  /// O nome no Spotify (include_groups).
  final String apiName;
}

/// Um lançamento do artista (álbum, single, EP, coletânea...).
class Release {
  const Release({
    required this.item,
    required this.group,
    this.year,
    this.tracks = 0,
  });
  final MusicItem item;
  final ReleaseGroup group;
  final String? year;
  final int tracks;

  /// O Spotify guarda EPs como "single": de 4 faixas para cima, é EP.
  bool get isEp => group == ReleaseGroup.single && tracks >= 4;
}

/// A página do artista, do jeito do Spotify: as mais ouvidas e a
/// discografia por tipo.
class ArtistPage {
  const ArtistPage({
    required this.uri,
    required this.name,
    this.image,
    this.followers,
    this.genres = const [],
    this.popular = const [],
    this.popularity = const {},
    this.releases = const {},
    this.hasMore = const {},
  });

  final String uri;
  final String name;
  final String? image;

  /// Seguidores no Spotify (se o Spotify disser).
  final int? followers;
  final List<String> genres;

  /// As mais ouvidas, da mais para a menos.
  final List<Song> popular;

  /// Popularidade de 0 a 100, por música (se o Spotify disser).
  final Map<String, int> popularity;

  final Map<ReleaseGroup, List<Release>> releases;

  /// Ainda há mais lançamentos desse grupo para carregar.
  final Map<ReleaseGroup, bool> hasMore;

  MusicItem get item => MusicItem(
    kind: MusicKind.artist,
    title: name,
    thumbnail: image,
    browseId: uri,
  );
}
