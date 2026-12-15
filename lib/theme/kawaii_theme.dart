import 'package:material_ui/material_ui.dart';

import 'fonts.dart';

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
    this.rainbow,
    this.hood,
    this.charm,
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

  /// Bolinhas do fundo em arco-íris (no lugar de [dot]), em diagonal.
  final List<Color>? rainbow;

  /// Cor do capuz da coelhinha de capuz (nos temas que têm).
  final Color? hood;

  /// Cor das pétalas da florzinha do capuz.
  final Color? charm;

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
      rainbow: o.rainbow,
      hood: o.hood,
      charm: o.charm,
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

  static const unicornio = KawaiiPalette(
    id: 'unicornio',
    name: 'Marshmallow de Unicórnio',
    tagline: 'Arco-íris pastel, nuvenzinhas e muito brilho.',
    isDark: false,
    bg: Color(0xFFF8EEFF),
    dot: Color(0xFFFFFFFF),
    paper: Color(0xFFFFFEFF),
    soft: Color(0xFFFBE3F6),
    ink: Color(0xFFB072C9),
    text: Color(0xFF5B3470),
    muted: Color(0xFF9A7AAE),
    accent: Color(0xFFFF9ED2),
    covers: [
      Color(0xFFFFC8DD),
      Color(0xFFFFE3B8),
      Color(0xFFFFF6B0),
      Color(0xFFC9F2D6),
      Color(0xFFC6E4FF),
      Color(0xFFE1CCFF),
    ],
    rainbow: [
      Color(0xFFFFD0DF),
      Color(0xFFFFE2C2),
      Color(0xFFFFF3B8),
      Color(0xFFD4F2D9),
      Color(0xFFD0E6FF),
      Color(0xFFE6D6FF),
    ],
  );

  static const ceu = KawaiiPalette(
    id: 'ceu',
    name: 'Céu de Algodão',
    tagline: 'Azul-bebê, nuvens fofinhas e um solzinho tímido.',
    isDark: false,
    bg: Color(0xFFDDEEFF),
    dot: Color(0xFFF3F9FF),
    paper: Color(0xFFFFFFFF),
    soft: Color(0xFFD2E7FF),
    ink: Color(0xFF4F86C6),
    text: Color(0xFF1F3D66),
    muted: Color(0xFF6A86A8),
    accent: Color(0xFF7FB6F5),
    covers: [
      Color(0xFFC6E2FF),
      Color(0xFFFFE6A8),
      Color(0xFFFFD3E2),
      Color(0xFFD3F2E4),
    ],
  );

  static const sereia = KawaiiPalette(
    id: 'sereia',
    name: 'Conchinha de Sereia',
    tagline: 'Água-marinha, conchinhas e pérolas.',
    isDark: false,
    bg: Color(0xFFD9F4F2),
    dot: Color(0xFFF2FFFD),
    paper: Color(0xFFFFFFFF),
    soft: Color(0xFFC8EEEA),
    ink: Color(0xFF2E9C9A),
    text: Color(0xFF17504F),
    muted: Color(0xFF5C8F8D),
    accent: Color(0xFF5FD0C8),
    covers: [
      Color(0xFFB6EEE8),
      Color(0xFFE6D6FF),
      Color(0xFFFFD6E5),
      Color(0xFFCFE8FF),
    ],
  );

  static const algodao = KawaiiPalette(
    id: 'algodao',
    name: 'Algodão-Doce',
    tagline: 'Rosa e azul, como no parquinho.',
    isDark: false,
    bg: Color(0xFFFCE9F5),
    dot: Color(0xFFE6F2FF),
    paper: Color(0xFFFFFFFF),
    soft: Color(0xFFFFDDF0),
    ink: Color(0xFFD36BA6),
    text: Color(0xFF6A2D55),
    muted: Color(0xFFA86E93),
    accent: Color(0xFF8CC8F7),
    covers: [
      Color(0xFFFFCDE6),
      Color(0xFFC8E4FF),
      Color(0xFFFFD9F0),
      Color(0xFFD5EEFF),
    ],
  );

  static const sakura = KawaiiPalette(
    id: 'sakura',
    name: 'Chuva de Sakura',
    tagline: 'Pétalas de cerejeira e chá verde.',
    isDark: false,
    bg: Color(0xFFFFEDF1),
    dot: Color(0xFFFFF9FA),
    paper: Color(0xFFFFFFFE),
    soft: Color(0xFFFFE0E7),
    ink: Color(0xFF6E9C5B),
    text: Color(0xFF4D3B3F),
    muted: Color(0xFF8C7A7E),
    accent: Color(0xFFF39BB2),
    covers: [
      Color(0xFFFFD3DE),
      Color(0xFFD9EFC9),
      Color(0xFFFFF0D1),
      Color(0xFFE8DAFF),
    ],
  );

  static const chocolate = KawaiiPalette(
    id: 'chocolate',
    name: 'Chocolate Quente',
    tagline: 'Cacau, chantilly e marshmallow.',
    isDark: false,
    bg: Color(0xFFF3E4D7),
    dot: Color(0xFFFBF3EC),
    paper: Color(0xFFFFFCF8),
    soft: Color(0xFFEEDAC8),
    ink: Color(0xFF8A5A3C),
    text: Color(0xFF4A2D1C),
    muted: Color(0xFF8C6A55),
    accent: Color(0xFFF4A9B8),
    covers: [
      Color(0xFFE9CDB4),
      Color(0xFFFFE0E6),
      Color(0xFFF8EED8),
      Color(0xFFD8C3E8),
    ],
  );

  static const limonada = KawaiiPalette(
    id: 'limonada',
    name: 'Limonada Rosa',
    tagline: 'Limão-siciliano com morango.',
    isDark: false,
    bg: Color(0xFFFFF7CC),
    dot: Color(0xFFFFFCEB),
    paper: Color(0xFFFFFFFA),
    soft: Color(0xFFFFEFA6),
    ink: Color(0xFFD06A86),
    text: Color(0xFF6B3B4B),
    muted: Color(0xFFA07B6A),
    accent: Color(0xFFF7C948),
    covers: [
      Color(0xFFFFF0A0),
      Color(0xFFFFC9D6),
      Color(0xFFD7F2C2),
      Color(0xFFFFE2B8),
    ],
  );

  static const galaxia = KawaiiPalette(
    id: 'galaxia',
    name: 'Galáxia de Bolso',
    tagline: 'Modo escuro: azul-noite, planetinhas e ciano.',
    isDark: true,
    bg: Color(0xFF101A33),
    dot: Color(0xFF1A2748),
    paper: Color(0xFF172443),
    soft: Color(0xFF223563),
    ink: Color(0xFF7FD8F2),
    text: Color(0xFFEEF6FF),
    muted: Color(0xFFA8BBD9),
    accent: Color(0xFF9C8CFF),
    face: Color(0xFFFFFFFF),
    covers: [
      Color(0xFF8FD9F5),
      Color(0xFFC9B8FF),
      Color(0xFFFFB8D9),
      Color(0xFFFFE39A),
    ],
  );

  static const matcha = KawaiiPalette(
    id: 'matcha',
    name: 'Matcha Latte',
    tagline: 'Verde matcha, leitinho e doce de feijão.',
    isDark: false,
    bg: Color(0xFFE6F0D8),
    dot: Color(0xFFF6FBEF),
    paper: Color(0xFFFFFFFC),
    soft: Color(0xFFDCEBC7),
    ink: Color(0xFF6C8F45),
    text: Color(0xFF34461F),
    muted: Color(0xFF76875F),
    accent: Color(0xFFA9CC7A),
    covers: [
      Color(0xFFD3EBB6),
      Color(0xFFF1DCC4),
      Color(0xFFFFE2E6),
      Color(0xFFE6E0C8),
    ],
  );

  static const morcego = KawaiiPalette(
    id: 'morcego',
    name: 'Morceguinho Fofo',
    tagline: 'Modo escuro: roxo, abóbora e muita fofura.',
    isDark: true,
    bg: Color(0xFF1F1A24),
    dot: Color(0xFF2C2533),
    paper: Color(0xFF29222F),
    soft: Color(0xFF3A2F43),
    ink: Color(0xFFFFA95E),
    text: Color(0xFFFFF3E8),
    muted: Color(0xFFC9B8C9),
    accent: Color(0xFFB784F5),
    face: Color(0xFFFFF8F0),
    covers: [
      Color(0xFFFFB877),
      Color(0xFFC9A2FF),
      Color(0xFFA8E6A1),
      Color(0xFFFFE08A),
    ],
  );

  /// Um dragãozinho preto de chifres dourados (só inspirado nos dragões das
  /// histórias de fantasia).
  static const dragao = KawaiiPalette(
    id: 'dragao',
    name: 'Dragãozinho de Fogo',
    tagline: 'Modo escuro: preto, vermelho-fogo e dourado, com um dragãozinho.',
    isDark: true,
    bg: Color(0xFF161012),
    dot: Color(0xFF231719),
    paper: Color(0xFF20161A),
    soft: Color(0xFF3A1C21),
    ink: Color(0xFFFF5A5F),
    text: Color(0xFFFFF1E6),
    muted: Color(0xFFD1B3AE),
    accent: Color(0xFFF5C451),
    face: Color(0xFF2E2427),
    covers: [
      Color(0xFFFF8A80),
      Color(0xFFF7CF6B),
      Color(0xFFFFB37A),
      Color(0xFFE5A3B0),
    ],
  );

  /// Bichinhos azuis numa floresta que brilha no escuro.
  static const navi = KawaiiPalette(
    id: 'navi',
    name: 'Floresta que Brilha',
    tagline: 'Modo escuro: bichinhos azuis e plantinhas que brilham no escuro.',
    isDark: true,
    bg: Color(0xFF07182B),
    dot: Color(0xFF0F2742),
    paper: Color(0xFF0D2238),
    soft: Color(0xFF15365A),
    ink: Color(0xFF55F0DC),
    text: Color(0xFFE6FBFF),
    muted: Color(0xFF9CC3D6),
    accent: Color(0xFFC88BFF),
    face: Color(0xFF79C4F2),
    covers: [
      Color(0xFF6FE6D8),
      Color(0xFFC9A0FF),
      Color(0xFF8FEA9F),
      Color(0xFFFF9FD8),
    ],
  );

  /// Gótico romântico, das histórias de castelos nas montanhas.
  static const gotico = KawaiiPalette(
    id: 'gotico',
    name: 'Rosa Gótica',
    tagline: 'Modo escuro: vinho, preto e prata, com rosas e morceguinhos.',
    isDark: true,
    bg: Color(0xFF150D11),
    dot: Color(0xFF22151B),
    paper: Color(0xFF1F141A),
    soft: Color(0xFF3B1E2A),
    ink: Color(0xFFCFC8D6),
    text: Color(0xFFF6EFF3),
    muted: Color(0xFFB7A6B0),
    accent: Color(0xFFDB5C77),
    face: Color(0xFFF4EEF3),
    covers: [
      Color(0xFFD98A9C),
      Color(0xFFB9B3C9),
      Color(0xFFC4789A),
      Color(0xFFE6D6E0),
    ],
  );

  /// Uma saga no espaço, numa galáxia bem distante.
  static const saga = KawaiiPalette(
    id: 'saga',
    name: 'Galáxia Bem Distante',
    tagline: 'Modo escuro: espaço sem fim, estrelinhas e brilho de neon.',
    isDark: true,
    bg: Color(0xFF090A10),
    dot: Color(0xFF181A24),
    paper: Color(0xFF13151E),
    soft: Color(0xFF232736),
    ink: Color(0xFFFFE34D),
    text: Color(0xFFF6F6F0),
    muted: Color(0xFFAAAEBA),
    accent: Color(0xFF55C8FF),
    face: Color(0xFFD2AD84),
    covers: [
      Color(0xFF7FD3FF),
      Color(0xFFFFE680),
      Color(0xFF8CF0A0),
      Color(0xFFFF8C8C),
    ],
  );

  /// Uma escola de magia: pergaminho, vinho, dourado e corujinhas.
  static const magia = KawaiiPalette(
    id: 'magia',
    name: 'Escola de Magia',
    tagline: 'Pergaminho, vinho e dourado, com corujinhas e estrelinhas.',
    isDark: false,
    bg: Color(0xFFF2E4C8),
    dot: Color(0xFFFAF1DD),
    paper: Color(0xFFFFFBF0),
    soft: Color(0xFFF0D8B2),
    ink: Color(0xFF7D2330),
    text: Color(0xFF3A1A1E),
    muted: Color(0xFF86675A),
    accent: Color(0xFFE2B44C),
    face: Color(0xFFFFFAF0),
    covers: [
      Color(0xFFEBB8BC),
      Color(0xFFF4DA8E),
      Color(0xFFD5C2E6),
      Color(0xFFC9DBB8),
    ],
  );

  /// Uma coelhinha rebelde de capuz preto, em lilás-acinzentado.
  static const rebelde = KawaiiPalette(
    id: 'rebelde',
    name: 'Coelhinha Rebelde',
    tagline: 'Lilás-acinzentado, com detalhes pretos e rosinha.',
    isDark: false,
    bg: Color(0xFFD8D1E2),
    dot: Color(0xFFE6E1EE),
    paper: Color(0xFFF5F2F9),
    soft: Color(0xFFC8BDD9),
    ink: Color(0xFF2A2433),
    text: Color(0xFF221D29),
    muted: Color(0xFF675D75),
    accent: Color(0xFFFF8FC0),
    face: Color(0xFFFFFFFF),
    hood: Color(0xFF2A2433),
    charm: Color(0xFFFF8FC0),
    covers: [
      Color(0xFFC4B8D8),
      Color(0xFFFFC2DA),
      Color(0xFFF2EEF7),
      Color(0xFFDCCBEE),
    ],
  );

  /// Uma coelhinha doce de capuz rosa (branco e rosa).
  static const capuz = KawaiiPalette(
    id: 'capuz',
    name: 'Capuzinho Rosa',
    tagline: 'Branco e rosa, com uma coelhinha de capuz e florzinha.',
    isDark: false,
    bg: Color(0xFFFFF0F5),
    dot: Color(0xFFFFFFFF),
    paper: Color(0xFFFFFFFF),
    soft: Color(0xFFFFDCE8),
    ink: Color(0xFFE0709A),
    text: Color(0xFF5A2A3C),
    muted: Color(0xFF9A6A7E),
    accent: Color(0xFFFF9EC0),
    face: Color(0xFFFFFFFF),
    hood: Color(0xFFFFB6CF),
    charm: Color(0xFFFFFFFF),
    covers: [
      Color(0xFFFFC4D8),
      Color(0xFFFFFFFF),
      Color(0xFFFFE3A8),
      Color(0xFFE8D4F0),
    ],
  );

  /// Um sapinho verde de olhos no alto da cabeça e bochechas rosadas.
  static const sapinho = KawaiiPalette(
    id: 'sapinho',
    name: 'Sapinho do Lago',
    tagline: 'Verde-sapinho, branco e azul-lagoa, com um sapinho de bochechas rosadas.',
    isDark: false,
    bg: Color(0xFFE2F4DA),
    dot: Color(0xFFF3FBEF),
    paper: Color(0xFFFFFFFF),
    soft: Color(0xFFD0ECC3),
    ink: Color(0xFF3E8F4A),
    text: Color(0xFF22422A),
    muted: Color(0xFF5E7E63),
    accent: Color(0xFF79CF68),
    face: Color(0xFF9EDB8A),
    covers: [
      Color(0xFFC6EBB8),
      Color(0xFFBFE3F5),
      Color(0xFFFFD6E0),
      Color(0xFFFFF1B0),
    ],
  );

  static const all = [
    morango,
    lavanda,
    menta,
    mel,
    meiaNoite,
    unicornio,
    ceu,
    sereia,
    algodao,
    sakura,
    chocolate,
    limonada,
    galaxia,
    matcha,
    morcego,
    dragao,
    navi,
    gotico,
    saga,
    magia,
    rebelde,
    capuz,
    sapinho,
  ];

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
  final font = AppFonts.current;
  return TextStyle(
    fontFamily: display ? font.display : font.body,
    fontSize: size * (display ? font.displayScale : font.bodyScale),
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
    fontFamily: AppFonts.current.body,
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
