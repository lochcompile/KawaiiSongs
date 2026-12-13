import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import 'playlist_page.dart';

enum HomeMood { forYou, liked, recent, newest }

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.showHeader,
    required this.onExplore,
  });

  /// Abre a busca do YouTube Music já com um termo.
  final ValueChanged<String> onExplore;

  /// No celular a página mostra a coelhinha + logo no topo; no Windows isso fica na barra lateral.
  final bool showHeader;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  HomeMood _mood = HomeMood.forYou;

  static String greeting(DateTime now) {
    final h = now.hour;
    if (h < 5) return 'Boa madrugada, fofura!';
    if (h < 12) return 'Bom dia, fofura!';
    if (h < 18) return 'Boa tarde, fofura!';
    return 'Boa noite, fofura!';
  }

  List<Song> _songsFor(LibraryService lib) => switch (_mood) {
    HomeMood.forYou => ([
      ...lib.recentSongs,
      ...lib.likedSongs,
      ...lib.songs,
    ]).toSet().toList(),
    HomeMood.liked => lib.likedSongs,
    HomeMood.recent => lib.recentSongs,
    HomeMood.newest => lib.newestSongs,
  };

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final songs = _songsFor(lib);
    final quick = songs.take(6).toList();
    final playlists = lib.playlistNames;

    return CustomScrollView(
      slivers: [
        if (widget.showHeader)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 4),
              child: Row(
                children: [
                  const Bunny(size: 42),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'Kawaii'),
                          TextSpan(
                            text: 'Songs',
                            style: TextStyle(color: p.accent),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(
                        23,
                        weight: 700,
                        display: true,
                        color: p.text,
                      ),
                    ),
                  ),
                  RoundIconButton(
                    icon: Icons.library_add_rounded,
                    label: 'Adicionar músicas do aparelho',
                    onPressed: () => importMusic(context),
                  ),
                  const ThemeSwitchButton(),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          sliver: SliverList.list(
            children: [
              Text(
                greeting(DateTime.now()),
                style: kStyle(
                  28,
                  weight: 600,
                  display: true,
                  color: p.text,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Que tal um cafuné em forma de música?',
                style: kStyle(14.5, weight: 600, color: p.muted),
              ),
              const SizedBox(height: 16),
              _Discover(onExplore: widget.onExplore),
              const SizedBox(height: 18),
              if (lib.isEmpty &&
                  lib.recentSongs.isEmpty &&
                  lib.likedSongs.isEmpty)
                EmptyBunny(
                  title: 'Sua biblioteca está vazia',
                  message: 'Toque num clima acima para ouvir do YouTube Music,\nou traga suas músicas (MP3, M4A, FLAC, OGG, OPUS, WAV).',
                  action: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      PillButton(
                        icon: Icons.library_add_rounded,
                        label: 'Adicionar músicas',
                        onPressed: () => importMusic(context),
                      ),
                      if (LibraryService.canImportFolder)
                        PillButton(
                          icon: Icons.create_new_folder_rounded,
                          label: 'Adicionar pasta',
                          filled: false,
                          onPressed: () => importMusic(context, folder: true),
                        ),
                    ],
                  ),
                )
              else ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final (m, label) in [
                        (HomeMood.forYou, 'Para você'),
                        (HomeMood.liked, 'Curtidas'),
                        (HomeMood.recent, 'Recentes'),
                        (HomeMood.newest, 'Novidades'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: KawaiiChip(
                            label: label,
                            selected: _mood == m,
                            onTap: () => setState(() => _mood = m),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                SectionTitle(
                  'Escolhas rápidas',
                  trailing: songs.isEmpty
                      ? null
                      : TextButton.icon(
                          onPressed: () {
                            if (!player.shuffle) player.toggleShuffle();
                            player.playQueue(songs);
                          },
                          icon: const Icon(Icons.shuffle_rounded, size: 18),
                          label: const Text('Misturar tudo'),
                        ),
                ),
                const SizedBox(height: 8),
                if (quick.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      _mood == HomeMood.liked
                          ? 'Toque no coração de uma música para ela aparecer aqui.'
                          : 'Toque uma musiquinha e ela aparece aqui.',
                      style: kStyle(14, weight: 600, color: p.muted),
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = c.maxWidth > 760 ? 2 : 1;
                      final w = (c.maxWidth - (cols - 1) * 8) / cols;
                      return Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final (i, s) in quick.indexed)
                            SizedBox(
                              width: w,
                              child: SongTile(
                                song: s,
                                onTap: () => player.playQueue(songs, start: i),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                const SizedBox(height: 22),
                SectionTitle('Suas playlists'),
                const SizedBox(height: 10),
                if (playlists.isEmpty)
                  Text(
                    'Crie playlists na Biblioteca ou pelo menu de cada música.',
                    style: kStyle(14, weight: 600, color: p.muted),
                  )
                else
                  SizedBox(
                    height: 170,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: playlists.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, i) =>
                          PlaylistCard(name: playlists[i], index: i),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Climas para descobrir músicas no YouTube Music: cartões de vidro em degradê.
class _Discover extends StatelessWidget {
  const _Discover({required this.onExplore});
  final ValueChanged<String> onExplore;

  static const moods = [
    ('Lo-fi fofinho', 'lofi cute', Icons.cloud_rounded),
    ('J-pop', 'j-pop hits', Icons.star_rounded),
    ('K-pop', 'k-pop hits', Icons.favorite_rounded),
    ('Anime', 'anime opening songs', Icons.auto_awesome_rounded),
    ('City pop', 'japanese city pop', Icons.nightlight_round),
    ('Pop BR', 'pop brasileiro hits', Icons.music_note_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Descobrir no YouTube Music'),
        const SizedBox(height: 10),
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: moods.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final (label, query, icon) = moods[i];
              final g = p.coverGradient(i);
              return SizedBox(
                width: 132,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: g,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: p.glassEdge, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: g.colors.last.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(26),
                      onTap: () => onExplore(query),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(icon, color: p.motif, size: 26),
                            Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(
                                15,
                                weight: 800,
                                color: p.isDark ? p.motif : p.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class PlaylistCard extends StatelessWidget {
  const PlaylistCard({
    super.key,
    required this.name,
    required this.index,
    this.size = 120,
  });
  final String name;
  final int index;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final count = context.watch<LibraryService>().playlist(name).length;
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: () => Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => PlaylistPage(name: name))),
      child: SizedBox(
        width: size,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SongCover(
              colorIndex: index,
              motif: Motif.values[(index + 3) % Motif.values.length],
              size: size,
              radius: 26,
            ),
            const SizedBox(height: 8),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: kStyle(13.5, weight: 800, color: p.text),
            ),
            Text(
              count == 1 ? '1 música' : '$count músicas',
              style: kStyle(12, weight: 600, color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}
