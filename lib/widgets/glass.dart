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

/// Painel de vidro: borra o que está atrás, tem brilho no topo e borda clarinha.
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = 26,
    this.padding = EdgeInsets.zero,
    this.blur = 22,
    this.tint,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  /// 0 = sem desfoque (mais leve, para itens de lista).
  final double blur;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final shape = BorderRadius.circular(radius);
    final base = tint ?? p.glass;
    Widget box = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: p.glassEdge, width: 1.2),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
              base,
              Colors.white,
              p.isDark ? 0.06 : 0.35,
            )!.withValues(alpha: base.a + 0.12),
            base,
          ],
        ),
      ),
      child: Stack(
        children: [
          // Reflexo de luz no topo do vidro.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 28,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(radius),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withValues(alpha: p.isDark ? 0.10 : 0.45),
                      Colors.white.withValues(alpha: 0),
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
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: box,
      );
    }
    return ClipRRect(borderRadius: shape, child: box);
  }
}

/// Botão principal em degradê com brilho (play, "Tocar tudo").
class GradientButton extends StatelessWidget {
  const GradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    required this.label,
    this.size,
    this.radius = 999,
    this.padding = EdgeInsets.zero,
  });

  final VoidCallback? onPressed;
  final Widget child;
  final String label;
  final Size? size;
  final double radius;
  final EdgeInsetsGeometry padding;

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
            boxShadow: [
              BoxShadow(
                color: p.accent.withValues(alpha: 0.38),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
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
