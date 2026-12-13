import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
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

/// Celular (Android): navegação embaixo + mini player.
/// Tela larga (Windows): barra lateral, painel "Tocando agora" e barra de player.
class Shell extends StatefulWidget {
  const Shell({super.key});

  /// Largura a partir da qual usamos o layout de computador.
  static const desktopBreakpoint = 900.0;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;

  Widget _page(bool desktop) => switch (_tab) {
    0 => HomePage(showHeader: !desktop),
    1 => const SearchPage(),
    2 => const LibraryPage(),
    _ => const ThemesPage(),
  };

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final desktop = MediaQuery.sizeOf(context).width >= Shell.desktopBreakpoint;
    final page = KeyedSubtree(key: ValueKey(_tab), child: _page(desktop));

    if (desktop) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Column(
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Sidebar(selected: _tab, onSelect: (i) => setState(() => _tab = i)),
                  Expanded(child: page),
                  const NowPlayingPanel(),
                ],
              ),
            ),
            const DesktopPlayerBar(),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(bottom: false, child: page),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const MiniPlayer(),
          NavigationBarTheme(
            data: NavigationBarThemeData(
              backgroundColor: p.surface,
              indicatorColor: p.soft,
              surfaceTintColor: Colors.transparent,
              labelTextStyle: WidgetStateProperty.resolveWith(
                (s) => kStyle(
                  12,
                  weight: s.contains(WidgetState.selected) ? 800 : 600,
                  color: s.contains(WidgetState.selected) ? p.text : p.muted,
                ),
              ),
              iconTheme: WidgetStateProperty.resolveWith(
                (s) => IconThemeData(color: s.contains(WidgetState.selected) ? p.text : p.muted),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [for (final d in _dests) NavigationDestination(icon: Icon(d.icon), label: d.label)],
            ),
          ),
        ],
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
    return Container(
      width: 230,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(right: BorderSide(color: p.line)),
      ),
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 14),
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
                  style: kStyle(21, weight: 700, display: true, color: p.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          for (final (i, d) in _dests.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: i == selected ? p.soft : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onSelect(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(
                      children: [
                        Icon(d.icon, size: 21, color: i == selected ? p.text : p.muted),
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
          const Spacer(),
          Text('Feito com carinho\ne muitas cenouras.', style: kStyle(12, weight: 600, color: p.muted)),
        ],
      ),
    );
  }
}
