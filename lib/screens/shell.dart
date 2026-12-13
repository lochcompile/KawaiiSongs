import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/player_widgets.dart';
import '../services/library_service.dart';
import '../l10n/l10n.dart';
import 'discover_page.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'playlist_page.dart';
import 'search_page.dart';
import 'themes_page.dart';

class _Dest {
  const _Dest(this.critter, this.label);
  final CritterKind critter;
  final String label;
}

/// Cada aba tem um bichinho: coelhinha, pandinha, gatinho, ursinho e pintinho.
const _dests = [
  _Dest(CritterKind.bunny, 'Início'),
  _Dest(CritterKind.panda, 'Descobrir'),
  _Dest(CritterKind.cat, 'Buscar'),
  _Dest(CritterKind.bear, 'Biblioteca'),
  _Dest(CritterKind.chick, 'Ajustes'),
];

/// Celular (Android): barra de navegação com bichinhos + mini player.
/// Tela larga (Windows): barra lateral, janelinha "Tocando agora" e barra de player.
class Shell extends StatefulWidget {
  const Shell({super.key});

  /// Largura a partir da qual usamos o layout de computador.
  static const desktopBreakpoint = 900.0;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  String? _explore;
  int _exploreCount = 0;

  void _openExplore(String query) => setState(() {
    _explore = query;
    _exploreCount++;
    _tab = 2;
  });

  Widget _page(bool desktop) => switch (_tab) {
    0 => HomePage(showHeader: !desktop, onExplore: _openExplore),
    1 => DiscoverPage(onSearch: _openExplore),
    2 => SearchPage(
      key: ValueKey('search$_exploreCount'),
      initialQuery: _explore,
    ),
    3 => const LibraryPage(),
    _ => const ThemesPage(),
  };

  void _select(int i) => setState(() {
    _tab = i;
    if (i != 2) _explore = null;
  });

  @override
  Widget build(BuildContext context) {
    final desktop = MediaQuery.sizeOf(context).width >= Shell.desktopBreakpoint;
    final page = AnimatedSwitcher(
      duration: const Duration(milliseconds: 260),
      child: KeyedSubtree(
        key: ValueKey('$_tab-$_exploreCount'),
        child: _page(desktop),
      ),
    );

    if (desktop) {
      return KawaiiBackdrop(
        child: Scaffold(
          body: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Sidebar(selected: _tab, onSelect: _select),
                    Expanded(child: page),
                    const NowPlayingPanel(),
                  ],
                ),
              ),
              const DesktopPlayerBar(),
            ],
          ),
        ),
      );
    }

    return KawaiiBackdrop(
      child: Scaffold(
        extendBody: true,
        body: SafeArea(bottom: false, child: page),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const MiniPlayer(),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                child: KawaiiNavBar(selected: _tab, onSelect: _select),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra de navegação com traço; o item ativo ganha fundo, contorno e o
/// bichinho dele fica pulando.
class KawaiiNavBar extends StatelessWidget {
  const KawaiiNavBar({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Panel(
      radius: 24,
      child: SizedBox(
        height: 66,
        child: Row(
          children: [
            for (final (i, d) in _dests.indexed)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  label: context.tr(d.label),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          width: 50,
                          height: 36,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            color: i == selected ? p.soft : Colors.transparent,
                            border: Border.all(
                              color: i == selected ? p.ink : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Critter(
                            d.critter,
                            size: 30,
                            bounce: i == selected,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          context.tr(d.label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: kStyle(
                            11,
                            weight: 900,
                            color: i == selected ? p.ink : p.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  static const _friends = [
    CritterKind.cat,
    CritterKind.panda,
    CritterKind.chick,
    CritterKind.bear,
    CritterKind.bunny,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final playing = context.select<PlayerService, bool>((pl) => pl.isPlaying);
    final playlists = context.watch<LibraryService>().playlistNames;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: SizedBox(
        width: 206,
        child: Panel(
          padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    Bunny(size: 38, bounce: playing),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'KawaiiSongs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kStyle(
                          19,
                          weight: 600,
                          display: true,
                          color: p.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final (i, d) in _dests.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Semantics(
                    selected: i == selected,
                    button: true,
                    label: context.tr(d.label),
                    excludeSemantics: true,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: i == selected ? p.soft : Colors.transparent,
                        border: Border.all(
                          color: i == selected ? p.ink : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => onSelect(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                Critter(
                                  d.critter,
                                  size: 28,
                                  bounce: i == selected,
                                ),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    context.tr(d.label),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: kStyle(
                                      14,
                                      weight: 900,
                                      color: i == selected ? p.ink : p.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (playlists.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                  child: Row(
                    children: [
                      const Critter(CritterKind.chick, size: 20),
                      const SizedBox(width: 6),
                      Text(
                        'Playlists',
                        style: kStyle(
                          14,
                          weight: 600,
                          display: true,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.softPaper,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.ink, width: 2),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final (i, name) in playlists.indexed)
                          InkWell(
                            borderRadius: BorderRadius.circular(9),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PlaylistPage(name: name),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Row(
                                children: [
                                  Critter(
                                    _friends[i % _friends.length],
                                    size: 24,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: kStyle(
                                        13,
                                        weight: 800,
                                        color: p.text,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const Spacer(),
              const SizedBox(height: 8),
              const ThemeSwitchCard(),
            ],
          ),
        ),
      ),
    );
  }
}
