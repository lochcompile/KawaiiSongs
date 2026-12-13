import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/player_widgets.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'search_page.dart';
import 'themes_page.dart';

class _Dest {
  const _Dest(this.icon, this.label);
  final IconData icon;
  final String label;
}

const _dests = [
  _Dest(Icons.home_rounded, 'Início'),
  _Dest(Icons.search_rounded, 'Buscar'),
  _Dest(Icons.library_music_rounded, 'Biblioteca'),
  _Dest(Icons.palette_rounded, 'Temas'),
];

/// Celular (Android): barra de navegação de vidro flutuando + mini player.
/// Tela larga (Windows): barra lateral, painel "Tocando agora" e barra de player, tudo de vidro.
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
    _tab = 1;
  });

  Widget _page(bool desktop) => switch (_tab) {
    0 => HomePage(showHeader: !desktop, onExplore: _openExplore),
    1 => SearchPage(
      key: ValueKey('search$_exploreCount'),
      initialQuery: _explore,
    ),
    2 => const LibraryPage(),
    _ => const ThemesPage(),
  };

  void _select(int i) => setState(() {
    _tab = i;
    if (i != 1) _explore = null;
  });

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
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
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Glass(
                  radius: 30,
                  child: NavigationBarTheme(
                    data: NavigationBarThemeData(
                      backgroundColor: Colors.transparent,
                      indicatorColor: p.soft.withValues(alpha: 0.9),
                      surfaceTintColor: Colors.transparent,
                      height: 68,
                      labelTextStyle: WidgetStateProperty.resolveWith(
                        (s) => kStyle(
                          12,
                          weight: s.contains(WidgetState.selected) ? 800 : 600,
                          color: s.contains(WidgetState.selected)
                              ? p.text
                              : p.muted,
                        ),
                      ),
                      iconTheme: WidgetStateProperty.resolveWith(
                        (s) => IconThemeData(
                          color: s.contains(WidgetState.selected)
                              ? p.accent
                              : p.muted,
                        ),
                      ),
                    ),
                    child: NavigationBar(
                      selectedIndex: _tab,
                      onDestinationSelected: _select,
                      destinations: [
                        for (final d in _dests)
                          NavigationDestination(
                            icon: Icon(d.icon),
                            label: d.label,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final playing = context.select<PlayerService, bool>((pl) => pl.isPlaying);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 226,
        child: Glass(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Bunny(size: 44, bounce: playing),
                  const SizedBox(width: 8),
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
                        21,
                        weight: 700,
                        display: true,
                        color: p.text,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              for (final (i, d) in _dests.indexed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: i == selected
                          ? LinearGradient(
                              colors: [
                                p.soft.withValues(alpha: 0.95),
                                p.soft.withValues(alpha: 0.5),
                              ],
                            )
                          : null,
                    ),
                    child: Material(
                      type: MaterialType.transparency,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => onSelect(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                d.icon,
                                size: 21,
                                color: i == selected ? p.accent : p.muted,
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  d.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(
                                    14.5,
                                    weight: i == selected ? 800 : 700,
                                    color: i == selected ? p.text : p.muted,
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
              const Spacer(),
              Row(
                children: [
                  const ThemeSwitchButton(),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      p.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(12.5, weight: 700, color: p.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
