import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/settings_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';

/// Escolha entre os 5 temas fofos, com uma miniatura de cada.
class ThemesPage extends StatelessWidget {
  const ThemesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final settings = context.watch<SettingsService>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        Text(
          'Temas',
          style: kStyle(28, weight: 600, display: true, color: p.text),
        ),
        const SizedBox(height: 2),
        Text(
          'Escolha a roupinha do seu KawaiiSongs.',
          style: kStyle(14.5, weight: 600, color: p.muted),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth > 900 ? 3 : (c.maxWidth > 560 ? 2 : 1);
            final w = (c.maxWidth - (cols - 1) * 14) / cols;
            return Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final t in KawaiiThemes.all)
                  SizedBox(
                    width: w,
                    child: _ThemeCard(
                      palette: t,
                      selected: t.id == settings.palette.id,
                      onTap: () => settings.setTheme(t),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.palette,
    required this.selected,
    required this.onTap,
  });
  final KawaiiPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = palette;
    final current = context.kp;
    // A miniatura usa o próprio tema dela.
    return Semantics(
      selected: selected,
      button: true,
      label: 'Tema ${t.name}',
      child: Theme(
        data: buildKawaiiTheme(t),
        child: Material(
          color: t.soft2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(
              color: selected ? current.accent : current.line,
              width: selected ? 3 : 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 110,
                    decoration: BoxDecoration(
                      color: t.bg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const Bunny(size: 64),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  for (final (i, m) in [
                                    Motif.heart,
                                    Motif.star,
                                    Motif.cloud,
                                  ].indexed)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: SongCover(
                                        colorIndex: i,
                                        motif: m,
                                        size: 34,
                                        radius: 10,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      color: t.accent,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Icon(
                                      Icons.play_arrow_rounded,
                                      size: 16,
                                      color: t.onAccent,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Container(
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: t.soft,
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      alignment: Alignment.centerLeft,
                                      child: FractionallySizedBox(
                                        widthFactor: 0.45,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: t.accent,
                                            borderRadius: BorderRadius.circular(
                                              99,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.name,
                          style: kStyle(
                            18,
                            weight: 600,
                            display: true,
                            color: t.text,
                          ),
                        ),
                      ),
                      if (selected)
                        Icon(
                          Icons.check_circle_rounded,
                          color: t.accent,
                          semanticLabel: 'Tema atual',
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.tagline,
                    style: kStyle(13, weight: 600, color: t.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
