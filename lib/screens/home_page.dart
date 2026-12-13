import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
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
    if (h < 5) return 'Boa madrugada!';
    if (h < 12) return 'Bom dia!';
    if (h < 18) return 'Boa tarde!';
    return 'Boa noite!';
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

    final desktop = !widget.showHeader;
    final empty =
        lib.isEmpty && lib.recentSongs.isEmpty && lib.likedSongs.isEmpty;
    final chips = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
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
    );

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            desktop ? 6 : 16,
            desktop ? 14 : 8,
            desktop ? 6 : 16,
            24,
          ),
          sliver: SliverList.list(
            children: [
              if (desktop)
                Text(
                  greeting(DateTime.now()),
                  style: kStyle(30, weight: 600, display: true, color: p.text),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            greeting(DateTime.now()),
                            style: kStyle(13, weight: 700, color: p.muted),
                          ),
                          Text(
                            'Oi, coelhinho',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: kStyle(
                              26,
                              weight: 600,
                              display: true,
                              color: p.text,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const ThemeSwitchButton(),
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: Icons.add_rounded,
                      label: 'Adicionar músicas do aparelho',
                      onPressed: () => importMusic(context),
                    ),
                  ],
                ),
              const SizedBox(height: 14),
              if (!empty) ...[chips, const SizedBox(height: 18)],
              SectionTitle(
                desktop ? 'Descobrir no YouTube Music' : 'Descobrir',
                trailing: desktop ? null : const SectionLink('YouTube Music'),
              ),
              const SizedBox(height: 10),
              _Discover(onExplore: widget.onExplore, grid: desktop),
              const SizedBox(height: 18),
              if (empty)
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
                SectionTitle(
                  'Escolhas rápidas',
                  trailing: songs.isEmpty
                      ? null
                      : SectionLink(
                          'Misturar tudo',
                          onTap: () {
                            if (!player.shuffle) player.toggleShuffle();
                            player.playQueue(songs);
                          },
                        ),
                ),
                const SizedBox(height: 10),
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
                      final cols = c.maxWidth > 560 ? 2 : 1;
                      final w = ((c.maxWidth - (cols - 1) * 10) / cols)
                          .floorToDouble();
                      return Wrap(
                        spacing: 10,
                        runSpacing: 8,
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

/// Climas para descobrir músicas no YouTube Music: cartões em degradê com brilho.
class _Discover extends StatelessWidget {
  const _Discover({required this.onExplore, required this.grid});
  final ValueChanged<String> onExplore;

  /// No Windows os cartões ficam numa grade de 3 colunas.
  final bool grid;

  static const moods = [
    ('Lo-fi fofinho', 'lofi cute', Motif.cloud, 0, 1),
    ('J-pop', 'j-pop hits', Motif.star, 1, 2),
    ('K-pop', 'k-pop hits', Motif.heart, 2, 3),
    ('Anime', 'anime opening songs', Motif.moon, 3, 0),
    ('City pop', 'japanese city pop', Motif.cherry, 0, 2),
    ('Pop BR', 'pop brasileiro hits', Motif.star, 1, 3),
  ];

  Widget _card(BuildContext context, int i) {
    final p = context.kp;
    final (label, query, motif, a, b) = moods[i];
    const r = 20.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(p.covers[a], p.accent2, 0.2)!,
            Color.lerp(p.covers[b], p.accent, 0.4)!,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: p.shade,
            blurRadius: 20,
            spreadRadius: -10,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, 0.5],
                      colors: [
                        Colors.white.withValues(alpha: 0.35),
                        Colors.white.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: () => onExplore(query),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Opacity(
                          opacity: 0.92,
                          child: MotifIcon(motif, size: 26),
                        ),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              kStyle(
                                15.5,
                                weight: 600,
                                display: true,
                                color: Colors.white,
                              ).copyWith(
                                shadows: const [
                                  Shadow(
                                    color: Color(0x2E000000),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (grid) {
      return LayoutBuilder(
        builder: (context, c) {
          final cols = c.maxWidth > 900 ? 6 : 3;
          final w = ((c.maxWidth - (cols - 1) * 10) / cols).floorToDouble();
          return Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (var i = 0; i < moods.length; i++)
                SizedBox(width: w, height: 84, child: _card(context, i)),
            ],
          );
        },
      );
    }
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.only(bottom: 12),
        itemCount: moods.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) =>
            SizedBox(width: 124, child: _card(context, i)),
      ),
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
