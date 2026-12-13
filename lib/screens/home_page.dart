import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../l10n/l10n.dart';
import 'account_page.dart';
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

  static String greeting(BuildContext context, DateTime now) {
    final h = now.hour;
    if (h < 5) return context.tr('Boa madrugada!');
    if (h < 12) return context.tr('Bom dia!');
    if (h < 18) return context.tr('Boa tarde!');
    return context.tr('Boa noite!');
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
            (HomeMood.forYou, context.tr('Para você')),
            (HomeMood.liked, context.tr('Curtidas')),
            (HomeMood.recent, context.tr('Recentes')),
            (HomeMood.newest, context.tr('Novidades')),
          ])
            Padding(
              padding: const EdgeInsets.only(right: 7),
              child: KawaiiChip(
                label: label,
                icon: m == HomeMood.forYou
                    ? Icons.favorite_border_rounded
                    : null,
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
            desktop ? 4 : 14,
            desktop ? 32 : 30,
            desktop ? 4 : 14,
            24,
          ),
          sliver: SliverList.list(
            children: [
              _Banner(desktop: desktop),
              const SizedBox(height: 12),
              if (!empty) ...[chips, const SizedBox(height: 14)],
              SectionTitle(
                desktop
                    ? context.tr('Climas no YouTube Music')
                    : context.tr('Climas'),
                trailing: desktop ? null : const SectionLink('YouTube Music'),
              ),
              _Discover(onExplore: widget.onExplore, grid: desktop),
              const SizedBox(height: 10),
              if (empty)
                EmptyBunny(
                  title: context.tr('Sua biblioteca está vazia'),
                  message: context.tr(
                    'Toque num clima acima para ouvir do YouTube Music,\ntraga suas playlists de lá ou as músicas do aparelho.',
                  ),
                  action: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      PillButton(
                        icon: Icons.cloud_download_rounded,
                        label: context.tr('Trazer do YouTube Music'),
                        onPressed: () => openAccount(context),
                      ),
                      PillButton(
                        icon: Icons.library_add_rounded,
                        label: context.tr('Adicionar músicas'),
                        filled: false,
                        onPressed: () => importMusic(context),
                      ),
                      if (LibraryService.canImportFolder)
                        PillButton(
                          icon: Icons.create_new_folder_rounded,
                          label: context.tr('Adicionar pasta'),
                          filled: false,
                          onPressed: () => importMusic(context, folder: true),
                        ),
                    ],
                  ),
                )
              else ...[
                SectionTitle(
                  context.tr('Escolhas rápidas'),
                  trailing: songs.isEmpty
                      ? null
                      : SectionLink(
                          context.tr('Misturar tudo'),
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
                          ? context.tr(
                              'Toque no coração de uma música para ela aparecer aqui.',
                            )
                          : context.tr(
                              'Toque uma musiquinha e ela aparece aqui.',
                            ),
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
                        runSpacing: 9,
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
                SectionTitle(context.tr('Suas playlists')),
                if (playlists.isEmpty)
                  Text(
                    context.tr(
                      'Crie playlists na Biblioteca ou pelo menu de cada música.',
                    ),
                    style: kStyle(14, weight: 600, color: p.muted),
                  )
                else
                  SizedBox(
                    height: 176,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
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

/// Faixa de boas-vindas com um bichinho espiando por cima.
class _Banner extends StatelessWidget {
  const _Banner({required this.desktop});
  final bool desktop;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final hello = _HomePageState.greeting(context, DateTime.now());
    final Widget content;
    if (desktop) {
      content = Panel(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hello,
                    style: kStyle(
                      26,
                      weight: 600,
                      display: true,
                      color: p.text,
                    ),
                  ),
                  Text(
                    context.tr('O que vamos ouvir hoje?'),
                    style: kStyle(13.5, weight: 800, color: p.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 120),
          ],
        ),
      );
    } else {
      content = Panel(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hello, style: kStyle(12.5, weight: 800, color: p.muted)),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          context.tr('Oi, coelhinho'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: kStyle(
                            20,
                            weight: 600,
                            display: true,
                            color: p.text,
                            height: 1.15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const DoodleIcon(Doodle.heart, size: 20),
                    ],
                  ),
                ],
              ),
            ),
            const ThemeSwitchButton(),
            const SizedBox(width: 8),
            InkIconButton(
              icon: Icons.add_rounded,
              label: context.tr('Adicionar músicas do aparelho'),
              onPressed: () => importMusic(context),
            ),
          ],
        ),
      );
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        content,
        Positioned(
          top: -34,
          left: desktop ? null : 14,
          right: desktop ? 18 : null,
          child: PeekingCritters(
            desktop
                ? const [CritterKind.panda, CritterKind.cat]
                : const [CritterKind.bunny],
            size: 40,
          ),
        ),
      ],
    );
  }
}

/// Climas para descobrir músicas no YouTube Music: polaroides com bichinhos.
class _Discover extends StatelessWidget {
  const _Discover({required this.onExplore, required this.grid});
  final ValueChanged<String> onExplore;

  /// No Windows as polaroides ficam lado a lado, quebrando a linha.
  final bool grid;

  static const moods = [
    ('Lo-fi fofinho', 'lofi cute', CritterKind.bunny, 0),
    ('J-pop', 'j-pop hits', CritterKind.cat, 1),
    ('K-pop', 'k-pop hits', CritterKind.bear, 2),
    ('Anime', 'anime opening songs', CritterKind.panda, 3),
    ('City pop', 'japanese city pop', CritterKind.chick, 0),
    ('Pop BR', 'pop brasileiro hits', CritterKind.cat, 2),
  ];

  Widget _card(BuildContext context, int i, double width) {
    final p = context.kp;
    final (label, query, kind, c) = moods[i];
    return Polaroid(
      width: width,
      photoHeight: width * 0.71,
      angle: i.isEven ? -0.044 : 0.035,
      caption: context.tr(label),
      onTap: () => onExplore(query),
      photo: ColoredBox(
        color: p.cover(c),
        child: Center(child: Critter(kind, size: width * 0.5)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (grid) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
        child: Wrap(
          spacing: 14,
          runSpacing: 22,
          children: [
            for (var i = 0; i < moods.length; i++) _card(context, i, 118),
          ],
        ),
      );
    }
    return SizedBox(
      height: 158,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 12),
        itemCount: moods.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _card(context, i, 104),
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

  static const _kinds = [
    CritterKind.cat,
    CritterKind.panda,
    CritterKind.chick,
    CritterKind.bear,
    CritterKind.bunny,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final count = context.watch<LibraryService>().playlist(name).length;
    return SizedBox(
      width: size + 8,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Polaroid(
            width: size,
            photoHeight: size * 0.62,
            angle: index.isEven ? 0.03 : -0.035,
            caption: name,
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => PlaylistPage(name: name))),
            photo: ColoredBox(
              color: p.cover(index),
              child: Center(
                child: Critter(_kinds[index % _kinds.length], size: size * 0.5),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.songs(count),
            style: kStyle(12, weight: 800, color: p.muted),
          ),
        ],
      ),
    );
  }
}
