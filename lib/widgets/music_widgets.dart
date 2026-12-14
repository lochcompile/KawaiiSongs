import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import '../screens/artist_page.dart';
import '../screens/music_page.dart';
import '../services/online_music.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'common.dart';
import 'doodle.dart';

/// Capa de um álbum, artista ou playlist (a do Spotify, ou um bichinho).
class MusicCover extends StatelessWidget {
  const MusicCover({
    super.key,
    required this.item,
    this.size = 48,
    this.radius,
    this.border = true,
  });
  final MusicItem item;
  final double size;
  final double? radius;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final song = item.song;
    if (song != null) {
      return SongCover.forSong(
        song,
        size: size,
        radius: radius,
        border: border,
      );
    }
    final seed = item.title.codeUnits.fold<int>(7, (a, c) => a * 31 + c);
    return SongCover(
      colorIndex: seed.abs() % 4,
      motif: Motif.values[(seed.abs() ~/ 4) % Motif.values.length],
      size: size,
      radius: item.kind == MusicKind.artist ? size / 2 : radius,
      thumbnail: item.thumbnail,
      border: border,
    );
  }
}

IconData musicKindIcon(MusicKind k) => switch (k) {
  MusicKind.song => Icons.music_note_rounded,
  MusicKind.album => Icons.album_rounded,
  MusicKind.artist => Icons.person_rounded,
  MusicKind.playlist => Icons.queue_music_rounded,
};

/// Abre a página do artista pelo nome (o Spotify acha qual é).
void openArtist(BuildContext context, String name) {
  if (name.trim().isEmpty || name == Song.unknownArtist) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ArtistScreen(
        item: MusicItem(kind: MusicKind.artist, title: name),
      ),
    ),
  );
}

/// O nome do artista: tocando nele, abre a página do artista (só das músicas
/// online, quando há o catálogo do Spotify).
class ArtistLink extends StatelessWidget {
  const ArtistLink({super.key, required this.song, required this.style});
  final Song song;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      song.artistIn(context),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    final canOpen =
        song.isOnline &&
        song.artist != Song.unknownArtist &&
        context.read<OnlineMusic?>() != null;
    if (!canOpen) return text;
    return Semantics(
      link: true,
      label: context.tr('Ver artista'),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => openArtist(context, song.artist),
        child: Text(
          song.artistIn(context),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style.copyWith(
            decoration: TextDecoration.underline,
            decorationStyle: TextDecorationStyle.dotted,
            decorationColor: style.color,
          ),
        ),
      ),
    );
  }
}

/// Abre o álbum (ou single, EP) da música, como no Spotify.
Future<void> openSongAlbum(BuildContext context, Song song) async {
  final online = context.read<OnlineMusic?>();
  final id = song.videoId;
  if (online == null || id == null) return;
  MusicItem? album;
  try {
    album = await online.albumOf(id);
  } catch (_) {
    album = null;
  }
  if (!context.mounted) return;
  if (album?.browseId == null) {
    showCuteSnack(context, context.tr('Não achei o álbum desta música.'));
    return;
  }
  openMusicItem(context, album!);
}

/// Pode abrir o álbum ou o artista desta música (online, com o catálogo).
bool canBrowseSong(BuildContext context, Song song) =>
    song.isOnline && context.read<OnlineMusic?>() != null;

/// O título da música: tocando nele, abre o álbum dela (só das músicas
/// online, quando há o catálogo do Spotify).
class AlbumLink extends StatelessWidget {
  const AlbumLink({
    super.key,
    required this.song,
    required this.style,
    this.maxLines = 2,
  });
  final Song song;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      song.title,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    if (!canBrowseSong(context, song)) return text;
    return Semantics(
      link: true,
      label: context.tr('Ver álbum'),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => openSongAlbum(context, song),
        child: text,
      ),
    );
  }
}

/// Abre um álbum, artista ou playlist.
void openMusicItem(BuildContext context, MusicItem item) {
  if (item.browseId == null) return;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => item.kind == MusicKind.artist
          ? ArtistScreen(item: item)
          : MusicPageScreen(item: item),
    ),
  );
}

/// Uma linha de álbum, artista ou playlist (as músicas usam [SongTile]).
class MusicItemTile extends StatelessWidget {
  const MusicItemTile({super.key, required this.item, this.onTap});
  final MusicItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Panel(
      radius: 16,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap ?? () => openMusicItem(context, item),
          splashColor: p.ink.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 7, 10, 7),
            child: Row(
              children: [
                MusicCover(item: item, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kStyle(14.5, weight: 900, color: p.text),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Icon(
                            musicKindIcon(item.kind),
                            size: 15,
                            color: p.ink,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              item.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(13, weight: 600, color: p.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: p.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Uma prateleira de cartões (polaroides) que corre para o lado.
/// Músicas tocam ao tocar; o resto abre a página.
class MusicCardRow extends StatelessWidget {
  const MusicCardRow({super.key, required this.items, this.onPlay});
  final List<MusicItem> items;

  /// Tocar uma música da prateleira (a fila é a prateleira toda).
  final void Function(List<Song> songs, int index)? onPlay;

  @override
  Widget build(BuildContext context) {
    final songs = [
      for (final i in items)
        if (i.song != null) i.song!,
    ];
    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final it = items[i];
          return Semantics(
            button: true,
            label: '${it.title}, ${it.subtitle}',
            excludeSemantics: true,
            child: Polaroid(
              width: 124,
              photoHeight: 100,
              angle: i.isEven ? -0.03 : 0.03,
              caption: it.title,
              onTap: () {
                final s = it.song;
                if (s != null) {
                  final play =
                      onPlay ??
                      (l, i) =>
                          context.read<PlayerService>().playQueue(l, start: i);
                  play(songs, songs.indexOf(s));
                } else {
                  openMusicItem(context, it);
                }
              },
              photo: MusicCover(item: it, size: 124, radius: 0, border: false),
            ),
          );
        },
      ),
    );
  }
}

/// O "melhor resultado" da busca, em destaque.
class TopResultCard extends StatelessWidget {
  const TopResultCard({super.key, required this.item, required this.onPlay});
  final MusicItem item;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final playable = item.playable;
    return WindowPanel(
      title: context.tr('Melhor resultado'),
      icon: Doodle.star,
      buttons: const [WinGlyph.close],
      child: InkWell(
        onTap: playable ? onPlay : () => openMusicItem(context, item),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              MusicCover(item: item, size: 84, radius: 14),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(
                        19,
                        weight: 600,
                        display: true,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(musicKindIcon(item.kind), size: 15, color: p.ink),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            item.subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: kStyle(13, weight: 700, color: p.muted),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    PillButton(
                      icon: playable
                          ? Icons.play_arrow_rounded
                          : Icons.arrow_forward_rounded,
                      label: playable
                          ? context.tr('Tocar')
                          : context.tr('Abrir'),
                      onPressed: playable
                          ? onPlay
                          : () => openMusicItem(context, item),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
