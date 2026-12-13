import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/kawaii_theme.dart';

/// Liga/desliga as animações contínuas (as bolhas do fundo, a coelhinha dançando).
/// Os testes desligam para conseguir esperar a tela "assentar".
bool kawaiiMotion = true;

bool motionOn(BuildContext context) =>
    kawaiiMotion && !MediaQuery.disableAnimationsOf(context);

/// Fundo vivo: três bolhas grandes em degradê que flutuam devagar atrás de tudo.
/// Os painéis de vidro por cima borram essas cores (o efeito "liquid glass").
class KawaiiBackdrop extends StatefulWidget {
  const KawaiiBackdrop({super.key, required this.child, this.colors});

  final Widget child;

  /// Cores das bolhas; por padrão as do tema. O player usa as cores da capa.
  final List<Color>? colors;

  @override
  State<KawaiiBackdrop> createState() => _KawaiiBackdropState();
}

class _KawaiiBackdropState extends State<KawaiiBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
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
    final colors = widget.colors ?? p.blobs;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => CustomPaint(
              painter: _BlobsPainter(
                bg: p.bg,
                colors: colors,
                t: _c.value,
                strength: p.isDark ? 0.75 : 0.9,
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _BlobsPainter extends CustomPainter {
  _BlobsPainter({
    required this.bg,
    required this.colors,
    required this.t,
    required this.strength,
  });
  final Color bg;
  final List<Color> colors;
  final double t;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bg);
    final w = size.width, h = size.height;
    final r = math.max(w, h) * 0.62;
    final a = t * 2 * math.pi;
    final centers = [
      Offset(w * (0.12 + 0.10 * math.sin(a)), h * (0.10 + 0.08 * math.cos(a))),
      Offset(
        w * (0.92 + 0.08 * math.cos(a * 2)),
        h * (0.42 + 0.12 * math.sin(a)),
      ),
      Offset(
        w * (0.30 + 0.14 * math.cos(a)),
        h * (0.95 + 0.06 * math.sin(a * 2)),
      ),
    ];
    for (var i = 0; i < 3; i++) {
      final c = colors[i % colors.length];
      final rect = Rect.fromCircle(center: centers[i], radius: r);
      canvas.drawCircle(
        centers[i],
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              c.withValues(alpha: strength),
              c.withValues(alpha: 0),
            ],
          ).createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(_BlobsPainter old) =>
      old.t != t ||
      old.bg != bg ||
      old.strength != strength ||
      !listEquals(old.colors, colors);
}

bool listEquals(List<Color> a, List<Color> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Painel de vidro (liquid glass): borra o que está atrás, tem um degradê
/// translúcido, reflexo de luz na metade de cima, borda clarinha e sombra macia.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 22,
    this.padding = EdgeInsets.zero,
    this.blur = 22,
    this.tint,
    this.shadow = true,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// 0 = sem desfoque (mais leve, para itens de lista).
  final double blur;
  final Color? tint;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final shape = BorderRadius.circular(radius);
    final base = tint ?? p.glass;
    Widget box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: p.glassEdge),
        gradient: LinearGradient(
          begin: const Alignment(-0.35, -1),
          end: const Alignment(0.35, 1),
          colors: [
            base,
            base.withValues(alpha: base.a * 0.55),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: shape,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.45],
                    colors: [
                      p.glassHighlight,
                      p.glassHighlight.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
    if (blur > 0) {
      box = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur / 2, sigmaY: blur / 2),
        child: box,
      );
    }
    box = ClipRRect(borderRadius: shape, child: box);
    if (!shadow) return box;
    return CustomPaint(
      painter: OuterShadowPainter(radius: radius, color: p.shade),
      child: box,
    );
  }
}

/// Sombra só do lado de fora (como o box-shadow do CSS), para não
/// escurecer o vidro translúcido por dentro.
class OuterShadowPainter extends CustomPainter {
  OuterShadowPainter({
    required this.radius,
    required this.color,
    this.offset = 12,
    this.spread = -12,
    this.blur = 32,
  });
  final double radius;
  final Color color;
  final double offset;
  final double spread;
  final double blur;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(blur * 2 + offset))
        ..addRRect(rr),
    );
    canvas.drawRRect(
      rr.shift(Offset(0, offset)).inflate(spread),
      Paint()
        ..color = color
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur / 2),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(OuterShadowPainter old) =>
      old.radius != radius || old.color != color;
}

/// Botão principal em degradê com brilho colorido (play, "Tocar tudo").
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.label,
    this.size,
    this.radius = 999,
    this.padding = EdgeInsets.zero,
    this.glow = true,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String label;
  final Size? size;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          width: size?.width,
          height: size?.height,
          decoration: BoxDecoration(
            gradient: p.accentGradient,
            borderRadius: BorderRadius.circular(radius),
            boxShadow: glow
                ? [
                    BoxShadow(
                      color: p.accent.withValues(alpha: 0.6),
                      blurRadius: 24,
                      spreadRadius: -8,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: BorderRadius.circular(radius),
              onTap: onPressed,
              child: Padding(
                padding: padding,
                child: Center(widthFactor: 1, heightFactor: 1, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botão redondo de vidro só com ícone (tema, adicionar...).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.onLongPress,
    this.size = 44,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        child: SizedBox.square(
          dimension: size,
          child: Glass(
            radius: size / 2,
            blur: 16,
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                onLongPress: onLongPress,
                child: SizedBox.square(
                  dimension: size - 2,
                  child: Icon(icon, size: size * 0.5, color: p.text),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Barra de progresso arrastável: trilho translúcido, preenchimento em
/// degradê e bolinha branca.
class GradientSeekBar extends StatefulWidget {
  const GradientSeekBar({
    super.key,
    required this.value,
    required this.semanticValue,
    this.onChanged,
    this.onChangeEnd,
    this.trackHeight = 8,
    this.thumbSize = 18,
  });

  final double value;
  final String semanticValue;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeEnd;
  final double trackHeight;
  final double thumbSize;

  @override
  State<GradientSeekBar> createState() => _GradientSeekBarState();
}

class _GradientSeekBarState extends State<GradientSeekBar> {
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
              height: t + 14,
              child: Stack(
                alignment: Alignment.centerLeft,
                clipBehavior: Clip.none,
                children: [
                  Container(
                    height: widget.trackHeight,
                    decoration: BoxDecoration(
                      color: p.text.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(widget.trackHeight),
                    ),
                  ),
                  Container(
                    width: w * v,
                    height: widget.trackHeight,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [p.accent2, p.accent]),
                      borderRadius: BorderRadius.circular(widget.trackHeight),
                    ),
                  ),
                  Positioned(
                    left: (w * v - t / 2).clamp(-t / 2, w - t / 2),
                    child: Container(
                      width: t,
                      height: t,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x40000000),
                            blurRadius: 6,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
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
