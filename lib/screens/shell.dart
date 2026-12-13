import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/player_widgets.dart';
import '../services/library_service.dart';
import 'home_page.dart';
import 'library_page.dart';
import 'playlist_page.dart';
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
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: KawaiiNavBar(selected: _tab, onSelect: _select),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Barra de navegação de vidro flutuante; o item ativo ganha uma pílula em degradê.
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
    return Glass(
      radius: 30,
      child: SizedBox(
        height: 66,
        child: Row(
          children: [
            for (final (i, d) in _dests.indexed)
              Expanded(
                child: Semantics(
                  selected: i == selected,
                  button: true,
                  label: d.label,
                  excludeSemantics: true,
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onSelect(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOutCubic,
                          width: 54,
                          height: 30,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(15),
                            gradient: i == selected ? p.accentGradient : null,
                            boxShadow: i == selected
                                ? [
                                    BoxShadow(
                                      color: p.accent.withValues(alpha: 0.5),
                                      blurRadius: 14,
                                      spreadRadius: -5,
                                      offset: const Offset(0, 5),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(
                            d.icon,
                            size: 22,
                            color: i == selected ? p.onAccent : p.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          d.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: kStyle(
                            11.5,
                            weight: 800,
                            color: i == selected ? p.accent : p.muted,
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

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final playing = context.select<PlayerService, bool>((pl) => pl.isPlaying);
    final playlists = context.watch<LibraryService>().playlistNames;
    Widget item({
      IconData? icon,
      required String label,
      required bool active,
      required VoidCallback onTap,
    }) {
      final fg = active ? p.onAccent : p.muted;
      return Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: active ? p.accentGradient : null,
            boxShadow: active
                ? [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.45),
                      blurRadius: 18,
                      spreadRadius: -6,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: fg),
                      const SizedBox(width: 10),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kStyle(14, weight: 800, color: fg),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 220,
        child: Glass(
          radius: 22,
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  children: [
                    Bunny(size: 36, bounce: playing),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'KawaiiSongs',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kStyle(
                          20,
                          weight: 600,
                          display: true,
                          color: p.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              for (final (i, d) in _dests.indexed)
                item(
                  icon: d.icon,
                  label: d.label,
                  active: i == selected,
                  onTap: () => onSelect(i),
                ),
              if (playlists.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 4),
                  child: Text(
                    'Playlists',
                    style: kStyle(12, weight: 800, color: p.muted),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      for (final name in playlists)
                        item(
                          label: name,
                          active: false,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PlaylistPage(name: name),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ] else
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
