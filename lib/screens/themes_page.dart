import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/settings_service.dart';
import '../theme/fonts.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/equalizer_panel.dart';
import '../widgets/spotify_panel.dart';

/// Ajustes: o idioma, o Spotify, o equalizador e os temas fofos (com
/// miniatura), cada um no seu cantinho.
class ThemesPage extends StatelessWidget {
  const ThemesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(14, 30, 14, bottomGap(context)),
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
        SectionTitle(context.tr('Fontes')),
        const SizedBox(height: 8),
        const FontFolder(),
        const SizedBox(height: 22),
        SectionTitle(context.tr('Tamanho da interface')),
        const SizedBox(height: 8),
        const UiSizePicker(),
        const SizedBox(height: 22),
        SectionTitle(context.tr('Temas')),
        const SizedBox(height: 14),
        const ThemeCards(),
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
/// Uma pastinha: fechada mostra só o que está escolhido; tocando, abre
/// e mostra as opções.
class KawaiiFolder extends StatefulWidget {
  const KawaiiFolder({
    super.key,
    required this.title,
    required this.closedHint,
    required this.openHint,
    required this.builder,
    this.color,
  });

  /// O que está escolhido agora.
  final String title;
  final String closedHint;
  final String openHint;

  /// As opções; [close] fecha a pastinha.
  final Widget Function(BuildContext context, VoidCallback close) builder;

  /// A cor da pastinha (senão, a das capinhas do tema).
  final Color? color;

  @override
  State<KawaiiFolder> createState() => _KawaiiFolderState();
}

class _KawaiiFolderState extends State<KawaiiFolder> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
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
                        color: widget.color ?? p.cover(3),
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
                            widget.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: kStyle(15.5, weight: 900, color: p.text),
                          ),
                          Text(
                            _open ? widget.openHint : widget.closedHint,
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
                      child: widget.builder(
                        context,
                        () => setState(() => _open = false),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Os idiomas, guardadinhos numa pastinha.
class LanguageFolder extends StatelessWidget {
  const LanguageFolder({super.key});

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
    final settings = context.watch<SettingsService>();
    final current = settings.language;
    return KawaiiFolder(
      title: _label(context, current),
      closedHint: context.tr('Toque para ver os idiomas'),
      openHint: context.tr('{n} idiomas', {'n': AppLanguage.values.length - 1}),
      builder: (context, close) => Wrap(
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
                close();
              },
            ),
        ],
      ),
    );
  }
}

/// As fontes, guardadinhas numa pastinha: as fofinhas e as pixeladas.
class FontFolder extends StatelessWidget {
  const FontFolder({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final p = context.kp;
    final current = settings.font;
    Widget group(String title, bool pixel, VoidCallback close) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: Text(title, style: kStyle(13, weight: 800, color: p.muted)),
        ),
        for (final f in AppFonts.all.where((f) => f.pixel == pixel))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _FontTile(
              font: f,
              selected: f.id == current.id,
              onTap: () {
                settings.setFont(f);
                close();
              },
            ),
          ),
      ],
    );
    return KawaiiFolder(
      title: current.name,
      closedHint: context.tr('Toque para ver as fontes'),
      openHint: context.tr('{n} fontes', {'n': AppFonts.all.length}),
      builder: (context, close) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          group(context.tr('Fofinhas'), false, close),
          group(context.tr('Pixeladas'), true, close),
        ],
      ),
    );
  }
}

/// Uma fonte da lista, escrita nela mesma.
class _FontTile extends StatelessWidget {
  const _FontTile({
    required this.font,
    required this.selected,
    required this.onTap,
  });

  final AppFont font;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Material(
      color: selected ? p.soft : p.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.ink, width: selected ? 2.5 : 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'KawaiiSongs ♡',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: font.display,
                        fontSize: 20 * font.displayScale,
                        fontWeight: FontWeight.w700,
                        fontVariations: const [FontVariation('wght', 700)],
                        color: p.text,
                      ),
                    ),
                    Text(
                      '${font.name} · Aa Bb 123',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: font.body,
                        fontSize: 13.5 * font.bodyScale,
                        color: p.muted,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: p.ink,
                  semanticLabel: context.tr('Fonte atual'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// O tamanho da interface: smol, padrão, comfy ou big.
class UiSizePicker extends StatelessWidget {
  const UiSizePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final p = context.kp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in UiSize.values)
              KawaiiChip(
                label: context.tr(s.ptName),
                selected: settings.uiSize == s,
                onTap: () => settings.setUiSize(s),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('Botões, ícones e letras, tudo junto.'),
          style: kStyle(12.5, weight: 700, color: p.muted),
        ),
      ],
    );
  }
}

/// Os cartõezinhos dos temas, todos à mostra (tocando num, ele veste).
class ThemeCards extends StatelessWidget {
  const ThemeCards({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    final current = settings.palette;
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth > 860 ? 3 : (c.maxWidth > 520 ? 2 : 1);
        final w = ((c.maxWidth - (cols - 1) * 14) / cols).floorToDouble();
        return Wrap(
          spacing: 14,
          runSpacing: 16,
          children: [
            for (final t in KawaiiThemes.all)
              SizedBox(
                width: w,
                child: _ThemeCard(
                  palette: t,
                  critter: critterFor(t),
                  selected: t.id == current.id,
                  onTap: () => settings.setTheme(t),
                ),
              ),
          ],
        );
      },
    );
  }
}
