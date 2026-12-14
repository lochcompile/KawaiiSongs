import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/kawaii_theme.dart';
import 'art.dart';

/// Liga/desliga as animações contínuas (bolinhas do fundo, bichinhos piscando).
/// Os testes desligam para conseguir esperar a tela "assentar".
bool kawaiiMotion = true;

bool motionOn(BuildContext context) =>
    kawaiiMotion && !MediaQuery.disableAnimationsOf(context);

/// Sombra "carimbada" (sem desfoque) das caixas com traço.
List<BoxShadow> inkShadow(KawaiiPalette p, {double x = 3, double y = 4}) => [
  BoxShadow(color: p.shade, offset: Offset(x, y)),
];

/// Fundo de bolinhas que desliza devagar, com rabisquinhos (coração,
/// estrela, nota, brilho) subindo por trás de tudo.
class KawaiiBackdrop extends StatefulWidget {
  const KawaiiBackdrop({
    super.key,
    required this.child,
    this.tint,
    this.doodles = true,
  });

  final Widget child;

  /// Puxa o fundo para uma cor (o player usa a cor da capinha).
  final Color? tint;
  final bool doodles;

  @override
  State<KawaiiBackdrop> createState() => _KawaiiBackdropState();
}

class _KawaiiBackdropState extends State<KawaiiBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 40),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (motionOn(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final bg = widget.tint == null
        ? p.bg
        : Color.lerp(p.bg, widget.tint, p.isDark ? 0.18 : 0.35)!;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _DotsPainter(
                bg: bg,
                dot: p.dot,
                rainbow: p.rainbow,
                doodle: widget.doodles ? p.ink.withValues(alpha: 0.5) : null,
                t: _c.value,
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _DotsPainter extends CustomPainter {
  _DotsPainter({
    required this.bg,
    required this.dot,
    required this.doodle,
    required this.t,
    this.rainbow,
  });
  final Color bg;
  final Color dot;
  final List<Color>? rainbow;
  final Color? doodle;
  final double t;

  static const _gap = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final dx = (t * 240) % _gap, dy = (t * 120) % _gap;
    final paint = Paint()..color = dot;
    final colors = rainbow;
    // Faixas em diagonal que andam junto com as bolinhas.
    final shift = ((t * 240) ~/ _gap) + ((t * 120) ~/ _gap);
    var row = 0;
    for (var y = -_gap + dy; y < size.height + _gap; y += _gap, row++) {
      var col = 0;
      for (var x = -_gap + dx; x < size.width + _gap; x += _gap, col++) {
        if (colors != null && colors.isNotEmpty) {
          paint.color = colors[(row + col - shift) % colors.length];
        }
        canvas.drawCircle(Offset(x, y), 3.6, paint);
      }
    }
    final ink = doodle;
    if (ink == null) return;
    // Rabisquinhos que sobem, cada um no seu ritmo.
    for (var i = 0; i < 12; i++) {
      final speed = 3 + (i * 5) % 4; // voltas a cada 40 s
      final phase = (t * speed + i * 0.137) % 1.0;
      final fade = phase < 0.15
          ? phase / 0.15
          : (phase > 0.85 ? (1 - phase) / 0.15 : 1.0);
      final s = 14.0 + (i * 7) % 16;
      final x = size.width * (((i * 71) % 100) / 100);
      final y = size.height * 1.05 - phase * (size.height * 0.9 + 60);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(phase * 0.45);
      paintDoodle(
        canvas,
        Doodle.values[i % 4],
        s,
        ink.withValues(alpha: ink.a * 0.8 * fade),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) =>
      old.t != t ||
      old.bg != bg ||
      old.dot != dot ||
      old.doodle != doodle ||
      old.rainbow != rainbow;
}

enum Doodle { heart, star, note, spark, pencil }

/// Os botõezinhos da barra das janelinhas.
enum WinGlyph { heart, minimize, maximize, close }

/// Desenha um rabisquinho de [size] px com o canto em (0, 0).
void paintDoodle(Canvas canvas, Doodle d, double size, Color color) {
  canvas.save();
  canvas.scale(size / 24);
  final pen = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  switch (d) {
    case Doodle.heart:
      canvas.drawPath(
        Path()
          ..moveTo(12, 20)
          ..cubicTo(12, 20, 5, 15.6, 5, 10)
          ..arcToPoint(const Offset(12, 7.4), radius: const Radius.circular(4))
          ..arcToPoint(const Offset(19, 10), radius: const Radius.circular(4))
          ..cubicTo(19, 15.6, 12, 20, 12, 20),
        pen,
      );
    case Doodle.star:
      final path = Path();
      for (var i = 0; i < 10; i++) {
        final r = i.isEven ? 9.0 : 4.2;
        final a = -math.pi / 2 + i * math.pi / 5;
        final x = 12 + r * math.cos(a), y = 12.5 + r * math.sin(a);
        i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
      }
      canvas.drawPath(path..close(), pen);
    case Doodle.note:
      canvas.drawPath(
        Path()
          ..moveTo(9, 18)
          ..lineTo(9, 6)
          ..lineTo(19, 4)
          ..lineTo(19, 15),
        pen,
      );
      canvas.drawCircle(const Offset(6.5, 18), 2.5, pen);
      canvas.drawCircle(const Offset(16.5, 15), 2.5, pen);
    case Doodle.pencil:
      canvas.drawPath(
        Path()
          ..moveTo(5, 19)
          ..lineTo(6, 15)
          ..lineTo(16, 5)
          ..lineTo(19, 8)
          ..lineTo(9, 18)
          ..close()
          ..moveTo(14, 7)
          ..lineTo(17, 10),
        pen,
      );
    case Doodle.spark:
      canvas.drawPath(
        Path()
          ..moveTo(12, 3)
          ..lineTo(12, 9)
          ..moveTo(12, 15)
          ..lineTo(12, 21)
          ..moveTo(3, 12)
          ..lineTo(9, 12)
          ..moveTo(15, 12)
          ..lineTo(21, 12),
        pen,
      );
  }
  canvas.restore();
}

/// Um rabisquinho como widget (para títulos e enfeites).
class DoodleIcon extends StatelessWidget {
  const DoodleIcon(this.doodle, {super.key, this.size = 18, this.color});
  final Doodle doodle;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _DoodlePainter(doodle, color ?? context.kp.ink),
  );
}

class _DoodlePainter extends CustomPainter {
  _DoodlePainter(this.d, this.color);
  final Doodle d;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintDoodle(canvas, d, size.width, color);

  @override
  bool shouldRepaint(_DoodlePainter old) => old.d != d || old.color != color;
}

/// Caixa com traço: papel, contorno colorido, cantos redondos e uma sombra
/// carimbada. É a peça básica de toda a interface.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.radius = 18,
    this.padding = EdgeInsets.zero,
    this.fill,
    this.shadow = true,
    this.borderWidth = 2.5,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? fill;
  final bool shadow;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final r = BorderRadius.circular(radius);
    return Container(
      decoration: BoxDecoration(
        color: fill ?? p.paper,
        borderRadius: r,
        boxShadow: shadow ? inkShadow(p) : null,
      ),
      // O contorno vai por cima do conteúdo (a barrinha das janelas encosta nele).
      foregroundDecoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: p.ink, width: borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      padding: padding,
      child: child,
    );
  }
}

/// Janelinha fofa: uma caixa com barra de título (coração, traço e x), como nos
/// scrapbooks de computador antigo.
class WindowPanel extends StatelessWidget {
  const WindowPanel({
    super.key,
    required this.title,
    required this.child,
    this.icon,
    this.buttons = WindowBar.allButtons,
    this.radius = 16,
  });

  final String title;
  final Doodle? icon;
  final Widget child;
  final List<WinGlyph> buttons;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Panel(
      radius: radius,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WindowBar(title: title, icon: icon, buttons: buttons),
          child,
        ],
      ),
    );
  }
}

class WindowBar extends StatelessWidget {
  const WindowBar({
    super.key,
    required this.title,
    this.icon,
    this.buttons = allButtons,
    this.leading,
    this.trailing,
    this.big = false,
  });

  static const allButtons = [WinGlyph.heart, WinGlyph.minimize, WinGlyph.close];

  final String title;

  /// Rabisquinho antes do título.
  final Doodle? icon;
  final List<WinGlyph> buttons;
  final Widget? leading;
  final Widget? trailing;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final box = big ? 24.0 : 19.0;
    return Semantics(
      container: true,
      child: Container(
        padding: EdgeInsets.fromLTRB(big ? 10 : 12, 5, 8, 5),
        decoration: BoxDecoration(
          color: p.soft,
          border: Border(
            bottom: BorderSide(color: p.ink, width: big ? 3 : 2.5),
          ),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            if (icon != null) ...[
              DoodleIcon(icon!, size: big ? 17 : 15),
              const SizedBox(width: 5),
            ],
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kStyle(
                  big ? 15 : 13.5,
                  weight: 600,
                  display: true,
                  color: p.ink,
                ),
              ),
            ),
            ?trailing,
            ExcludeSemantics(
              child: Row(
                children: [
                  for (final b in buttons)
                    Container(
                      width: big ? 26 : box,
                      height: box,
                      margin: const EdgeInsets.only(left: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.paper,
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: p.ink, width: 2),
                      ),
                      child: CustomPaint(
                        size: Size.square(big ? 12 : 10),
                        painter: _WinGlyphPainter(b, p.ink),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WinGlyphPainter extends CustomPainter {
  _WinGlyphPainter(this.glyph, this.color);
  final WinGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.17
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (glyph) {
      case WinGlyph.heart:
        canvas.save();
        canvas.translate(-w * 0.12, -w * 0.1);
        paintDoodle(canvas, Doodle.heart, w * 1.25, color);
        canvas.restore();
      case WinGlyph.minimize:
        canvas.drawLine(
          Offset(w * 0.1, w * 0.55),
          Offset(w * 0.9, w * 0.55),
          pen,
        );
      case WinGlyph.maximize:
        canvas.drawRect(
          Rect.fromLTWH(w * 0.12, w * 0.12, w * 0.76, w * 0.76),
          pen,
        );
      case WinGlyph.close:
        canvas.drawLine(
          Offset(w * 0.15, w * 0.15),
          Offset(w * 0.85, w * 0.85),
          pen,
        );
        canvas.drawLine(
          Offset(w * 0.85, w * 0.15),
          Offset(w * 0.15, w * 0.85),
          pen,
        );
    }
  }

  @override
  bool shouldRepaint(_WinGlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// Botão com traço: preenchido (destaque ou tom suave), contorno e sombra
/// carimbada. Dá uma "afundadinha" quando é tocado.
class InkButton extends StatefulWidget {
  const InkButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.label,
    this.size,
    this.radius = 999,
    this.padding = EdgeInsets.zero,
    this.fill,
    this.shadow = true,
    this.borderWidth = 2.5,
    this.onLongPress,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final Widget child;
  final String label;
  final Size? size;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? fill;
  final bool shadow;
  final double borderWidth;

  @override
  State<InkButton> createState() => _InkButtonState();
}

class _InkButtonState extends State<InkButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final r = BorderRadius.circular(widget.radius);
    final press = _down ? 1.5 : 0.0;
    return Semantics(
      button: true,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          width: widget.size?.width,
          height: widget.size?.height,
          transform: Matrix4.translationValues(press, press, 0),
          decoration: BoxDecoration(
            color: widget.fill ?? p.accent,
            borderRadius: r,
            border: Border.all(color: p.ink, width: widget.borderWidth),
            boxShadow: widget.shadow
                ? inkShadow(p, x: 2 - press, y: 3 - press)
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: r,
              onTap: widget.onPressed,
              onLongPress: widget.onLongPress,
              onHighlightChanged: (v) => setState(() => _down = v),
              splashColor: p.ink.withValues(alpha: 0.12),
              highlightColor: Colors.transparent,
              child: Padding(
                padding: widget.padding,
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: ExcludeSemantics(child: widget.child),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo com traço só com ícone (tema, adicionar...).
class InkIconButton extends StatelessWidget {
  const InkIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.onLongPress,
    this.size = 42,
    this.fill,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final double size;
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return InkButton(
      label: label,
      onPressed: onPressed,
      onLongPress: onLongPress,
      size: Size.square(size),
      fill: fill ?? p.paper,
      borderWidth: 2,
      child: Icon(icon, size: size * 0.52, color: p.ink),
    );
  }
}

/// Barra de progresso com traço: trilho pontilhado, preenchimento com
/// contorno e uma coelhinha no lugar da bolinha.
class DottedSeekBar extends StatefulWidget {
  const DottedSeekBar({
    super.key,
    required this.value,
    required this.semanticValue,
    this.onChanged,
    this.onChangeEnd,
    this.bob = false,
    this.thumbSize = 30,
  });

  final double value;
  final String semanticValue;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// A coelhinha pula enquanto a música toca.
  final bool bob;
  final double thumbSize;

  @override
  State<DottedSeekBar> createState() => _DottedSeekBarState();
}

class _DottedSeekBarState extends State<DottedSeekBar> {
  double _at(Offset local, double width) => (local.dx / width).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final enabled = widget.onChanged != null;
    final v = widget.value.clamp(0.0, 1.0);
    final t = widget.thumbSize;
    return Semantics(
      slider: true,
      value: widget.semanticValue,
      enabled: enabled,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: enabled
                ? (d) => widget.onChanged!(_at(d.localPosition, w))
                : null,
            onHorizontalDragEnd: enabled
                ? (_) => widget.onChangeEnd?.call(widget.value)
                : null,
            onTapUp: enabled
                ? (d) {
                    final x = _at(d.localPosition, w);
                    widget.onChanged!(x);
                    widget.onChangeEnd?.call(x);
                  }
                : null,
            child: SizedBox(
              width: w,
              height: t + 2,
              child: Stack(
                alignment: Alignment.centerLeft,
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: DottedLinePainter(
                        color: p.ink.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                  Container(
                    width: math.max(10, w * v),
                    height: 10,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: p.ink, width: 2),
                    ),
                  ),
                  Positioned(
                    left: (w * v - t / 2).clamp(-t / 2, w - t / 2),
                    child: Critter(
                      CritterKind.bunny,
                      size: t,
                      bounce: widget.bob,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Barrinha de volume: um tubo com traço, cheio até onde está o volume.
class InkLevelBar extends StatelessWidget {
  const InkLevelBar({
    super.key,
    required this.value,
    required this.semanticValue,
    required this.onChanged,
  });
  final double value;
  final String semanticValue;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Semantics(
      slider: true,
      value: semanticValue,
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          void at(Offset o) => onChanged((o.dx / w).clamp(0.0, 1.0));
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (d) => at(d.localPosition),
            onTapUp: (d) => at(d.localPosition),
            child: SizedBox(
              height: 28,
              child: Center(
                child: Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: p.paper,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: p.ink, width: 2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: value.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: ColoredBox(color: p.accent),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Linha pontilhada horizontal, no meio da altura.
class DottedLinePainter extends CustomPainter {
  DottedLinePainter({required this.color, this.dot = 3, this.gap = 3});
  final Color color;
  final double dot;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += dot + gap) {
      canvas.drawRect(
        Rect.fromLTWH(x, y - dot / 2, math.min(dot, size.width - x), dot),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(DottedLinePainter old) =>
      old.color != color || old.dot != dot || old.gap != gap;
}

/// Linha tracejada horizontal (separador).
class DashedDivider extends StatelessWidget {
  const DashedDivider({super.key, this.height = 16});
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: CustomPaint(
      painter: _DashPainter(context.kp.ink.withValues(alpha: 0.4)),
    ),
  );
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + 6, size.width), y),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

/// Contorno tracejado de um retângulo arredondado (balão da próxima linha).
class DashedRRectPainter extends CustomPainter {
  DashedRRectPainter({
    required this.color,
    required this.radius,
    this.width = 2,
  });
  final Color color;
  final BorderRadius radius;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = radius.toRRect(Offset.zero & size).deflate(width / 2);
    final path = Path()..addRRect(rr);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, math.min(d + 5, m.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(DashedRRectPainter old) =>
      old.color != color || old.radius != radius || old.width != width;
}

/// Pedacinho de fita adesiva (washi tape).
class Tape extends StatelessWidget {
  const Tape({super.key, this.angle = -0.1, this.width = 54});
  final double angle;
  final double width;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Transform.rotate(
      angle: angle,
      child: CustomPaint(
        size: Size(width, 17),
        painter: _TapePainter(p.accent.withValues(alpha: 0.42)),
      ),
    );
  }
}

class _TapePainter extends CustomPainter {
  _TapePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 2;
    for (var y = 0.0; y < size.height; y += 5) {
      final end = math.min(y + 3, size.height);
      canvas.drawLine(Offset(1, y), Offset(1, end), edge);
      canvas.drawLine(
        Offset(size.width - 1, y),
        Offset(size.width - 1, end),
        edge,
      );
    }
  }

  @override
  bool shouldRepaint(_TapePainter old) => old.color != color;
}

/// Polaroide inclinada com fita adesiva: a "foto" em cima e uma legenda.
/// Com [onTap], ela endireita e sobe um pouquinho quando o mouse passa ou
/// quando é tocada.
class Polaroid extends StatefulWidget {
  const Polaroid({
    super.key,
    required this.photo,
    this.caption,
    this.width = 104,
    this.photoHeight = 74,
    this.angle = 0,
    this.twoTapes = false,
    this.big = false,
    this.onTap,
  });

  final Widget photo;
  final String? caption;
  final double width;
  final double photoHeight;

  /// Inclinação em radianos.
  final double angle;
  final bool twoTapes;
  final bool big;
  final VoidCallback? onTap;

  @override
  State<Polaroid> createState() => _PolaroidState();
}

class _PolaroidState extends State<Polaroid> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final big = widget.big;
    final pad = big ? 9.0 : 6.0;
    final card = Container(
      width: widget.width,
      padding: EdgeInsets.fromLTRB(pad, pad, pad, 0),
      decoration: BoxDecoration(
        color: p.paper,
        borderRadius: BorderRadius.circular(big ? 8 : 6),
        border: Border.all(color: p.ink, width: big ? 2.5 : 2),
        boxShadow: inkShadow(p, x: 2, y: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: widget.photoHeight,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(big ? 4 : 3),
            ),
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(big ? 4 : 3),
              border: Border.all(
                color: p.ink.withValues(alpha: 0.45),
                width: big ? 2 : 1.5,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: widget.photo,
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(2, big ? 5 : 3, 2, big ? 7 : 5),
            child: Text(
              widget.caption ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: kStyle(14, weight: 600, display: true, color: p.ink),
            ),
          ),
        ],
      ),
    );
    Widget result = Stack(
      clipBehavior: Clip.none,
      children: [
        card,
        if (widget.twoTapes) ...[
          const Positioned(top: -6, left: -18, child: Tape(angle: -0.6)),
          const Positioned(top: -6, right: -18, child: Tape(angle: 0.6)),
        ] else
          const Positioned(
            top: -9,
            left: 0,
            right: 0,
            child: Center(child: Tape(angle: -0.1)),
          ),
      ],
    );
    final lifted = _hover && widget.onTap != null;
    result = AnimatedRotation(
      turns: (lifted ? 0 : widget.angle) / (2 * math.pi),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: Offset(0, lifted ? -0.03 : 0),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        child: result,
      ),
    );
    if (widget.onTap == null) return result;
    return Semantics(
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _hover = true),
          onTapCancel: () => setState(() => _hover = false),
          onTapUp: (_) => setState(() => _hover = false),
          child: result,
        ),
      ),
    );
  }
}
