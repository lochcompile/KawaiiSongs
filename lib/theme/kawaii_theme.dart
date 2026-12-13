import 'package:material_ui/material_ui.dart';

/// Um tema fofo do KawaiiSongs. As cores são as mesmas dos mockups.
@immutable
class KawaiiPalette extends ThemeExtension<KawaiiPalette> {
  const KawaiiPalette({
    required this.id,
    required this.name,
    required this.tagline,
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.soft,
    required this.soft2,
    required this.accent,
    required this.onAccent,
    required this.text,
    required this.muted,
    required this.line,
    required this.covers,
    required this.motif,
    required this.face,
    required this.accent2,
    required this.blobs,
  });

  final String id;
  final String name;
  final String tagline;
  final bool isDark;

  /// Fundo das telas.
  final Color bg;

  /// Cartões, barras e listas.
  final Color surface;

  /// Tom suave principal (chips ativos, mini player, trilhas).
  final Color soft;

  /// Tom suave secundário.
  final Color soft2;

  /// Botões principais (play, chip ativo). Texto por cima usa [onAccent].
  final Color accent;
  final Color onAccent;
  final Color text;
  final Color muted;
  final Color line;

  /// Quatro cores pastel para as capinhas geradas.
  final List<Color> covers;

  /// Cor do desenhinho dentro das capinhas.
  final Color motif;

  /// Cor do rostinho da coelhinha mascote.
  final Color face;

  /// Segunda cor do degradê dos botões principais.
  final Color accent2;

  /// Três cores das "bolhas" em degradê que flutuam atrás de tudo.
  final List<Color> blobs;

  /// Superfície de vidro (liquid glass): translúcida para deixar o fundo aparecer.
  Color get glass => isDark
      ? surface.withValues(alpha: 0.55)
      : Colors.white.withValues(alpha: 0.5);

  /// Borda clarinha do vidro.
  Color get glassEdge => isDark
      ? Colors.white.withValues(alpha: 0.14)
      : Colors.white.withValues(alpha: 0.85);

  /// Reflexo de luz no topo do vidro.
  Color get glassHighlight => isDark
      ? Colors.white.withValues(alpha: 0.16)
      : Colors.white.withValues(alpha: 0.7);

  /// Sombra suave dos painéis.
  Color get shade =>
      isDark ? Colors.black.withValues(alpha: 0.4) : const Color(0x24501E3C);

  /// Degradê dos botões principais (da cor 2 para a cor de destaque).
  LinearGradient get accentGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent2, accent],
  );

  /// Degradê de uma capinha: a cor pastel e uma vizinha mais clara.
  LinearGradient coverGradient(int i) {
    final c = covers[i % covers.length];
    final n = covers[(i + 1) % covers.length];
    return LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(c, Colors.white, isDark ? 0.08 : 0.25)!,
        Color.lerp(c, n, 0.55)!,
      ],
    );
  }

  @override
  KawaiiPalette copyWith() => this;

  /// Mistura dois temas: é o que faz a troca de tema deslizar suavemente.
  @override
  KawaiiPalette lerp(covariant KawaiiPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    List<Color> l(List<Color> a, List<Color> b) => [
      for (var i = 0; i < a.length; i++) c(a[i], b[i % b.length]),
    ];
    final o = t < 0.5 ? this : other;
    return KawaiiPalette(
      id: o.id,
      name: o.name,
      tagline: o.tagline,
      isDark: o.isDark,
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      soft: c(soft, other.soft),
      soft2: c(soft2, other.soft2),
      accent: c(accent, other.accent),
      onAccent: c(onAccent, other.onAccent),
      text: c(text, other.text),
      muted: c(muted, other.muted),
      line: c(line, other.line),
      covers: l(covers, other.covers),
      motif: c(motif, other.motif),
      face: c(face, other.face),
      accent2: c(accent2, other.accent2),
      blobs: l(blobs, other.blobs),
    );
  }
}

class KawaiiThemes {
  KawaiiThemes._();

  static const morango = KawaiiPalette(
    id: 'morango',
    name: 'Morango com Leite',
    tagline: 'Rosa pastel, creme e bochechas coradas.',
    isDark: false,
    bg: Color(0xFFFFF4F6),
    surface: Color(0xFFFFFFFF),
    accent2: Color(0xFFF0609A),
    blobs: [Color(0xFFFFB3C9), Color(0xFFFFD9B0), Color(0xFFE7D4FF)],
    soft: Color(0xFFFFE1EA),
    soft2: Color(0xFFFFF0D9),
    accent: Color(0xFFD6336C),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF4A2433),
    muted: Color(0xFF8C4F66),
    line: Color(0xFFF6CAD8),
    covers: [
      Color(0xFFFF9EBB),
      Color(0xFFFFC99A),
      Color(0xFFC8B6FF),
      Color(0xFF9FDFC4),
    ],
    motif: Color(0xFFFFFFFF),
    face: Color(0xFFFFFFFF),
  );

  static const lavanda = KawaiiPalette(
    id: 'lavanda',
    name: 'Lavanda Sonhadora',
    tagline: 'Lilás, azul-bebê e nuvens.',
    isDark: false,
    bg: Color(0xFFF6F3FF),
    surface: Color(0xFFFFFFFF),
    accent2: Color(0xFF9B7BFF),
    blobs: [Color(0xFFC9B8FF), Color(0xFFFFC9E6), Color(0xFFB5E0FF)],
    soft: Color(0xFFE8E0FF),
    soft2: Color(0xFFDDF1FF),
    accent: Color(0xFF6A4BD1),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF2B2152),
    muted: Color(0xFF5F5390),
    line: Color(0xFFD9CEFB),
    covers: [
      Color(0xFFB9A5FF),
      Color(0xFFFFC2E2),
      Color(0xFFA9D8FF),
      Color(0xFFFFE3A3),
    ],
    motif: Color(0xFFFFFFFF),
    face: Color(0xFFFFFFFF),
  );

  static const menta = KawaiiPalette(
    id: 'menta',
    name: 'Menta & Pêssego',
    tagline: 'Verde-menta fresquinho com toques de pêssego.',
    isDark: false,
    bg: Color(0xFFF1FAF5),
    surface: Color(0xFFFFFFFF),
    accent2: Color(0xFF2FB58A),
    blobs: [Color(0xFFA8EBCB), Color(0xFFFFD0B8), Color(0xFFC2E6FF)],
    soft: Color(0xFFD4F2E3),
    soft2: Color(0xFFFFE4D6),
    accent: Color(0xFF157A5C),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF173A30),
    muted: Color(0xFF4B6E63),
    line: Color(0xFFBFE7D3),
    covers: [
      Color(0xFF8FDDBA),
      Color(0xFFFFBFA3),
      Color(0xFFB8E1FF),
      Color(0xFFFFE08A),
    ],
    motif: Color(0xFFFFFFFF),
    face: Color(0xFFFFFFFF),
  );

  static const mel = KawaiiPalette(
    id: 'mel',
    name: 'Bolinho de Mel',
    tagline: 'Amarelo-manteiga, mel e pêssego.',
    isDark: false,
    bg: Color(0xFFFFFAEC),
    surface: Color(0xFFFFFFFF),
    accent2: Color(0xFFE08A2E),
    blobs: [Color(0xFFFFE08A), Color(0xFFFFC2A8), Color(0xFFD4EDB5)],
    soft: Color(0xFFFFEDB8),
    soft2: Color(0xFFFFE0D0),
    accent: Color(0xFFA0521A),
    onAccent: Color(0xFFFFFFFF),
    text: Color(0xFF43300E),
    muted: Color(0xFF7A5A26),
    line: Color(0xFFF2DB98),
    covers: [
      Color(0xFFFFD166),
      Color(0xFFFFA98F),
      Color(0xFFBDE3A8),
      Color(0xFFF7B8D4),
    ],
    motif: Color(0xFFFFFFFF),
    face: Color(0xFFFFFFFF),
  );

  static const meiaNoite = KawaiiPalette(
    id: 'meianoite',
    name: 'Coelhinho da Meia-Noite',
    tagline: 'Modo escuro: céu roxo, estrelinhas e rosa neon.',
    isDark: true,
    bg: Color(0xFF17142B),
    surface: Color(0xFF221D3D),
    accent2: Color(0xFFB79CFF),
    blobs: [Color(0xFF5B3FA8), Color(0xFFB0408A), Color(0xFF2D5BA8)],
    soft: Color(0xFF2E2752),
    soft2: Color(0xFF2A2F55),
    accent: Color(0xFFFF8BC6),
    onAccent: Color(0xFF2A0F22),
    text: Color(0xFFF6F0FF),
    muted: Color(0xFFBCB2DE),
    line: Color(0xFF3B3366),
    covers: [
      Color(0xFFFF8BC6),
      Color(0xFF9F8CFF),
      Color(0xFF7CD6FF),
      Color(0xFFFFD47A),
    ],
    motif: Color(0xFF17142B),
    face: Color(0xFFF6F0FF),
  );

  static const all = [morango, lavanda, menta, mel, meiaNoite];

  static KawaiiPalette byId(String? id) =>
      all.firstWhere((p) => p.id == id, orElse: () => morango);
}

/// Estilo de texto com as fontes fofas embutidas (fontes variáveis).
TextStyle kStyle(
  double size, {
  double weight = 600,
  Color? color,
  bool display = false,
  double? height,
  double? letterSpacing,
}) {
  return TextStyle(
    fontFamily: display ? 'Fredoka' : 'Nunito',
    fontSize: size,
    fontWeight: FontWeight.lerp(
      FontWeight.w100,
      FontWeight.w900,
      (weight - 100) / 800,
    ),
    fontVariations: [FontVariation('wght', weight)],
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

ThemeData buildKawaiiTheme(KawaiiPalette p) {
  final scheme = ColorScheme(
    brightness: p.isDark ? Brightness.dark : Brightness.light,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.covers[1],
    onSecondary: p.text,
    surface: p.bg,
    onSurface: p.text,
    surfaceContainerHighest: p.soft,
    surfaceContainer: p.surface,
    outline: p.line,
    error: const Color(0xFFC62828),
    onError: Colors.white,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
    canvasColor: p.surface,
    fontFamily: 'Nunito',
    extensions: [p],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
    iconTheme: IconThemeData(color: p.text),
    dividerColor: p.line,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Color.lerp(
        p.surface,
        p.soft,
        0.4,
      )!.withValues(alpha: 0.96),
      contentTextStyle: kStyle(14, weight: 800, color: p.text),
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      shape: StadiumBorder(side: BorderSide(color: p.glassEdge)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      textStyle: kStyle(14, weight: 700, color: p.text),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.accent,
      inactiveTrackColor: p.soft,
      thumbColor: p.surface,
      overlayColor: p.accent.withValues(alpha: 0.12),
      trackHeight: 8,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: kStyle(15, weight: 600, color: p.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: p.line, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: p.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(999),
        borderSide: BorderSide(color: p.accent, width: 2),
      ),
    ),
  );
}

extension KawaiiContext on BuildContext {
  KawaiiPalette get kp => Theme.of(this).extension<KawaiiPalette>()!;
}
