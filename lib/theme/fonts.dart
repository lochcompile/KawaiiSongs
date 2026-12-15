/// As fontes do app (todas de licença livre, guardadas em assets/fonts,
/// com a licença de cada uma do lado).
class AppFont {
  const AppFont(
    this.id,
    this.name,
    this.display,
    this.body, {
    this.pixel = false,
    this.displayScale = 1,
    this.bodyScale = 1,
  });

  final String id;

  /// O nome da fonte (é nome próprio: não se traduz).
  final String name;

  /// A fonte dos títulos.
  final String display;

  /// A fonte dos textos.
  final String body;

  /// Fonte pixelada (de videogame).
  final bool pixel;

  /// Algumas fontes desenham as letras maiores ou menores que as outras:
  /// isto acerta o tamanho para o app ficar parecido com qualquer uma.
  final double displayScale;
  final double bodyScale;
}

class AppFonts {
  AppFonts._();

  static const fofinha = AppFont(
    'fofinha',
    'Fredoka + Nunito',
    'Fredoka',
    'Nunito',
  );

  static const all = [
    fofinha,
    AppFont('baloo', 'Baloo 2', 'Baloo2', 'Baloo2'),
    AppFont(
      'comfortaa',
      'Comfortaa',
      'Comfortaa',
      'Comfortaa',
      bodyScale: 0.95,
    ),
    AppFont('quicksand', 'Quicksand', 'Quicksand', 'Quicksand'),
    AppFont('mali', 'Mali', 'Mali', 'Mali', bodyScale: 0.96),
    AppFont('sniglet', 'Sniglet', 'Sniglet', 'Sniglet'),
    AppFont(
      'grandstander',
      'Grandstander',
      'Grandstander',
      'Grandstander',
      bodyScale: 0.95,
    ),
    AppFont(
      'patrick',
      'Patrick Hand',
      'PatrickHand',
      'PatrickHand',
      displayScale: 1.08,
      bodyScale: 1.08,
    ),
    AppFont('chewy', 'Chewy + Nunito', 'Chewy', 'Nunito', displayScale: 1.05),
    AppFont(
      'pixelify',
      'Pixelify Sans',
      'PixelifySans',
      'PixelifySans',
      pixel: true,
    ),
    AppFont(
      'fliperama',
      'Press Start 2P + Pixelify Sans',
      'PressStart2P',
      'PixelifySans',
      pixel: true,
      displayScale: 0.66,
    ),
    AppFont(
      'vt323',
      'VT323',
      'VT323',
      'VT323',
      pixel: true,
      displayScale: 1.3,
      bodyScale: 1.3,
    ),
    AppFont(
      'silkscreen',
      'Silkscreen + Pixelify Sans',
      'Silkscreen',
      'PixelifySans',
      pixel: true,
      displayScale: 0.82,
    ),
    AppFont(
      'jersey',
      'Jersey 10',
      'Jersey10',
      'Jersey10',
      pixel: true,
      displayScale: 1.22,
      bodyScale: 1.22,
    ),
    AppFont(
      'dotgothic',
      'DotGothic16',
      'DotGothic16',
      'DotGothic16',
      pixel: true,
      bodyScale: 0.95,
    ),
  ];

  static AppFont byId(String? id) =>
      all.firstWhere((f) => f.id == id, orElse: () => fofinha);

  /// A fonte escolhida agora (o SettingsService troca).
  static AppFont current = fofinha;
}

/// O tamanho da interface: tudo (botões, ícones e letras) fica menor ou
/// maior junto.
enum UiSize {
  smol('smol', 'Smol', 0.86),
  padrao('padrao', 'Padrão', 1),
  comfy('comfy', 'Comfy', 1.12),
  big('big', 'Big', 1.26);

  const UiSize(this.id, this.ptName, this.scale);
  final String id;

  /// O nome (é a chave da tradução).
  final String ptName;
  final double scale;

  static UiSize byId(String? id) =>
      values.firstWhere((s) => s.id == id, orElse: () => padrao);
}
