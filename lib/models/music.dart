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
