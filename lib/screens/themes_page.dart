import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/settings_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/equalizer_panel.dart';
import '../widgets/spotify_panel.dart';

/// Ajustes: os 5 temas fofos (com miniatura), o idioma e o equalizador.
class ThemesPage extends StatelessWidget {
  const ThemesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 30, 14, 24),
      children: [
        PageBanner(
          title: context.tr('Ajustes'),
          subtitle: context.tr('temas, idioma e som'),
          critter: CritterKind.chick,
        ),
        const SizedBox(height: 18),
        SectionTitle(context.tr('Idioma')),
        const SizedBox(height: 8),
        const LanguageFolder(),
        const SizedBox(height: 22),
        const SpotifyPanel(),
        const SizedBox(height: 22),
        SectionTitle(context.tr('Equalizador')),
        const SizedBox(height: 8),
        const EqualizerPanel(),
        const SizedBox(height: 22),
        SectionTitle(context.tr('Temas')),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth > 900 ? 3 : (c.maxWidth > 560 ? 2 : 1);
            final w = ((c.maxWidth - (cols - 1) * 14) / cols).floorToDouble();
            return Wrap(
              spacing: 14,
              runSpacing: 16,
              children: [
                for (final (i, t) in KawaiiThemes.all.indexed)
                  SizedBox(
                    width: w,
                    child: _ThemeCard(
                      palette: t,
                      critter: themeCritter(i),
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

/// Cartão de um tema, desenhado com as cores dele: uma janelinha com
/// bolinhas, o bichinho do tema e uma mini barra de player.
class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.palette,
    required this.critter,
    required this.selected,
    required this.onTap,
  });
  final KawaiiPalette palette;
  final CritterKind critter;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = palette;
    return Semantics(
      selected: selected,
      button: true,
      label: context.tr('Tema {name}', {'name': context.tr(t.name)}),
      excludeSemantics: true,
      child: Theme(
        data: buildKawaiiTheme(t),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: selected ? t.soft : t.paper,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: t.ink.withValues(alpha: 0.25),
                offset: selected ? const Offset(4, 5) : const Offset(3, 4),
              ),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: t.ink, width: selected ? 3 : 2.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WindowBar(
                    title: selected
                        ? context.tr('vestindo agora')
                        : context.tr('toque para vestir'),
                    icon: selected ? Doodle.heart : Doodle.spark,
                    buttons: const [WinGlyph.minimize, WinGlyph.close],
                  ),
                  SizedBox(
                    height: 104,
                    child: KawaiiBackdrop(
                      doodles: false,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                color: t.covers[0],
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: t.ink, width: 2),
                              ),
                              alignment: Alignment.center,
                              child: Critter(
                                critter,
                                size: 60,
                                bounce: selected,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      for (final i in [1, 2, 3])
                                        Container(
                                          width: 26,
                                          height: 26,
                                          margin: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: t.covers[i],
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: t.ink,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          color: t.accent,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: t.ink,
                                            width: 2,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Container(
                                          height: 10,
                                          decoration: BoxDecoration(
                                            color: t.paper,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: t.ink,
                                              width: 2,
                                            ),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          alignment: Alignment.centerLeft,
                                          child: FractionallySizedBox(
                                            widthFactor: 0.45,
                                            heightFactor: 1,
                                            child: ColoredBox(color: t.accent),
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
                    ),
                  ),
                  Container(height: 2.5, color: t.ink),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.tr(t.name),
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
                                color: t.ink,
                                semanticLabel: context.tr('Tema atual'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.tr(t.tagline),
                          style: kStyle(13, weight: 700, color: t.muted),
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
    );
  }
}

/// Os idiomas guardados numa pastinha: fechada mostra só o idioma atual;
/// tocando, ela abre com todos.
class LanguageFolder extends StatefulWidget {
  const LanguageFolder({super.key});

  @override
  State<LanguageFolder> createState() => _LanguageFolderState();
}

class _LanguageFolderState extends State<LanguageFolder> {
  bool _open = false;

  /// "한국어 · coreano": o nome no próprio idioma e, se for diferente, no
  /// idioma do app.
  String _label(BuildContext context, AppLanguage l) {
    if (l == AppLanguage.system) return context.tr('Do aparelho');
    final here = context.tr(l.ptName);
    return here.toLowerCase() == l.nativeName.toLowerCase()
        ? l.nativeName
        : '${l.nativeName} · $here';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final settings = context.watch<SettingsService>();
    final current = settings.language;
    final count = AppLanguage.values.length - 1;
    return Panel(
      radius: 20,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 40,
                      decoration: BoxDecoration(
                        color: p.cover(3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.ink, width: 2),
                      ),
                      child: Icon(
                        _open
                            ? Icons.folder_open_rounded
                            : Icons.folder_rounded,
                        color: p.ink,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _label(context, current),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: kStyle(15.5, weight: 900, color: p.text),
                          ),
                          Text(
                            _open
                                ? context.tr('{n} idiomas', {'n': count})
                                : context.tr('Toque para ver os idiomas'),
                            style: kStyle(12.5, weight: 700, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Icons.expand_more_rounded, color: p.ink),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: !_open
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final l in AppLanguage.values)
                            KawaiiChip(
                              label: _label(context, l),
                              icon: l == AppLanguage.system
                                  ? Icons.phone_android_rounded
                                  : null,
                              selected: current == l,
                              onTap: () {
                                settings.setLanguage(l);
                                setState(() => _open = false);
                              },
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
