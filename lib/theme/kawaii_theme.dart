import 'package:material_ui/material_ui.dart';

/// Um tema fofo do KawaiiSongs, no estilo "traço" (lineart): papel claro,
/// contorno colorido, fundo de bolinhas e bichinhos. As cores são as mesmas
/// do protótipo.
@immutable
class KawaiiPalette extends ThemeExtension<KawaiiPalette> {
  const KawaiiPalette({
    required this.id,
    required this.name,
    required this.tagline,
    required this.isDark,
    required this.bg,
    required this.dot,
    required this.paper,
    required this.soft,
    required this.ink,
    required this.text,
    required this.muted,
    required this.accent,
    required this.covers,
    this.face = Colors.white,
  });

  final String id;
  final String name;
  final String tagline;
  final bool isDark;

  /// Fundo das telas.
  final Color bg;

  /// Bolinhas do fundo.
  final Color dot;

  /// "Papel" das caixas, cartões e barras.
  final Color paper;

  /// Tom suave (item ativo, barra das janelinhas, balão da letra atual).
  final Color soft;

  /// Cor do traço: contornos, ícones e links.
  final Color ink;
  final Color text;
  final Color muted;

  /// Cor de destaque (botão de tocar, barra de progresso, coração).
  final Color accent;

  /// Texto/ícone em cima da cor de destaque.
  Color get onAccent => isDark ? bg : text;

  /// Quatro cores pastel para o fundo das capinhas e polaroides.
  final List<Color> covers;

  /// Cor do rostinho dos bichinhos.
  final Color face;

  /// Bochechas coradas dos bichinhos.
  static const blush = Color(0xFFFF9BB8);

  /// Olhinhos e boca dos bichinhos.
  static const eye = Color(0xFF4A2A3A);

  Color get surface => paper;

  /// Linhas finas (divisórias, trilhos).
  Color get line => ink.withValues(alpha: 0.35);

  /// A sombra "carimbada" (sem desfoque) das caixas.
  Color get shade => ink.withValues(alpha: 0.25);

  /// Meio-termo entre o papel e o tom suave.
  Color get softPaper => Color.lerp(paper, soft, 0.5)!;

  Color cover(int i) => covers[i % covers.length];

  @override
  KawaiiPalette copyWith() => this;

  /// Mistura dois temas: é o que faz a troca de tema deslizar suavemente.
  @override
  KawaiiPalette lerp(covariant KawaiiPalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    final o = t < 0.5 ? this : other;
    return KawaiiPalette(
      id: o.id,
      name: o.name,
      tagline: o.tagline,
      isDark: o.isDark,
      bg: c(bg, other.bg),
      dot: c(dot, other.dot),
      paper: c(paper, other.paper),
      soft: c(soft, other.soft),
      ink: c(ink, other.ink),
      text: c(text, other.text),
      muted: c(muted, other.muted),
      accent: c(accent, other.accent),
      covers: [
        for (var i = 0; i < covers.length; i++)
          c(covers[i], other.covers[i % other.covers.length]),
      ],
      face: c(face, other.face),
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
    bg: Color(0xFFFFE6EE),
    dot: Color(0xFFFFF7FA),
    paper: Color(0xFFFFFDFE),
    soft: Color(0xFFFFDDE8),
    ink: Color(0xFFC2577C),
    text: Color(0xFF6E2C47),
    muted: Color(0xFFA2687F),
    accent: Color(0xFFF28AB0),
    covers: [
      Color(0xFFFFC7D8),
      Color(0xFFFFDDBF),
      Color(0xFFE2D3FF),
      Color(0xFFC9EEDC),
    ],
  );

  static const lavanda = KawaiiPalette(
    id: 'lavanda',
    name: 'Lavanda Sonhadora',
    tagline: 'Lilás, azul-bebê e nuvens.',
    isDark: false,
    bg: Color(0xFFECE6FF),
    dot: Color(0xFFFAF8FF),
    paper: Color(0xFFFFFEFF),
    soft: Color(0xFFE4DBFF),
    ink: Color(0xFF7A5CC8),
    text: Color(0xFF3B2C6B),
    muted: Color(0xFF7D70A6),
    accent: Color(0xFFAE96FF),
    covers: [
      Color(0xFFD6CAFF),
      Color(0xFFFFD3E8),
      Color(0xFFC9E6FF),
      Color(0xFFFFE9B5),
    ],
  );

  static const menta = KawaiiPalette(
    id: 'menta',
    name: 'Menta & Pêssego',
    tagline: 'Verde-menta fresquinho com toques de pêssego.',
    isDark: false,
    bg: Color(0xFFDFF5EA),
    dot: Color(0xFFF6FFFA),
    paper: Color(0xFFFFFFFE),
    soft: Color(0xFFCFF0DF),
    ink: Color(0xFF3C8C70),
    text: Color(0xFF1F4A3C),
    muted: Color(0xFF5F8577),
    accent: Color(0xFF6DCFA8),
    covers: [
      Color(0xFFB9EDD5),
      Color(0xFFFFD8C6),
      Color(0xFFCFEAFF),
      Color(0xFFFFEDAA),
    ],
  );

  static const mel = KawaiiPalette(
    id: 'mel',
    name: 'Bolinho de Mel',
    tagline: 'Amarelo-manteiga, mel e pêssego.',
    isDark: false,
    bg: Color(0xFFFFF0C9),
    dot: Color(0xFFFFFAEC),
    paper: Color(0xFFFFFEF7),
    soft: Color(0xFFFFE8AE),
    ink: Color(0xFFB0702F),
    text: Color(0xFF5A3B12),
    muted: Color(0xFF8E6B3C),
    accent: Color(0xFFF5B259),
    covers: [
      Color(0xFFFFE39A),
      Color(0xFFFFC9B5),
      Color(0xFFD8F0C6),
      Color(0xFFFBCFE2),
    ],
  );

  static const meiaNoite = KawaiiPalette(
    id: 'meianoite',
    name: 'Coelhinho da Meia-Noite',
    tagline: 'Modo escuro: céu roxo, estrelinhas e rosa neon.',
    isDark: true,
    bg: Color(0xFF1E1A38),
    dot: Color(0xFF2B2652),
    paper: Color(0xFF29234B),
    soft: Color(0xFF3A3168),
    ink: Color(0xFFF3A9CF),
    text: Color(0xFFF8F0FF),
    muted: Color(0xFFC4B8E6),
    accent: Color(0xFFFF8BC6),
    face: Color(0xFFFFF6FB),
    covers: [
      Color(0xFFFFA4CF),
      Color(0xFFBBAAFF),
      Color(0xFF95DAFF),
      Color(0xFFFFDB94),
    ],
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
    primary: p.ink,
    onPrimary: p.paper,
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
    iconTheme: IconThemeData(color: p.ink),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.ink,
      selectionColor: p.accent.withValues(alpha: 0.4),
      selectionHandleColor: p.ink,
    ),
    dividerColor: p.line,
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.paper,
      contentTextStyle: kStyle(14, weight: 800, color: p.text),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: StadiumBorder(side: BorderSide(color: p.ink, width: 2.5)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.paper,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        side: BorderSide(color: p.ink, width: 2.5),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: p.ink, width: 2.5),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.paper,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: p.ink, width: 2),
      ),
      textStyle: kStyle(14, weight: 700, color: p.text),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.ink, width: 1.5),
      ),
      textStyle: kStyle(12.5, weight: 800, color: p.text),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.paper,
      hintStyle: kStyle(15, weight: 600, color: p.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.ink, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.ink, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.ink, width: 2.5),
      ),
    ),
  );
}

extension KawaiiContext on BuildContext {
  KawaiiPalette get kp => Theme.of(this).extension<KawaiiPalette>()!;
}
