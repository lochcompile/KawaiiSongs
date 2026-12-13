import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/song.dart';
import '../theme/kawaii_theme.dart';
import 'glass.dart';

/// A coelhinha mascote do KawaiiSongs (desenhada em código, sem imagens).
class Bunny extends StatelessWidget {
  const Bunny({super.key, this.size = 40, this.bounce = false});

  final double size;

  /// Quando true, a coelhinha balança no ritmo (usado enquanto toca música).
  final bool bounce;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final painter = CustomPaint(
      size: Size.square(size),
      painter: _BunnyPainter(p),
    );
    if (!bounce || !motionOn(context)) {
      return Semantics(label: 'Coelhinha do KawaiiSongs', child: painter);
    }
    return Semantics(
      label: 'Coelhinha dançando',
      child: _Bouncy(child: painter),
    );
  }
}

class _Bouncy extends StatefulWidget {
  const _Bouncy({required this.child});
  final Widget child;

  @override
  State<_Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<_Bouncy> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value * 2 * math.pi;
        return Transform.translate(
          offset: Offset(0, -2.5 * math.sin(t).abs()),
          child: Transform.rotate(angle: 0.06 * math.sin(t), child: child),
        );
      },
      child: widget.child,
    );
  }
}

class _BunnyPainter extends CustomPainter {
  _BunnyPainter(this.p);
  final KawaiiPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 64);
    final stroke = Paint()
      ..color = p.text
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    final face = Paint()..color = p.face;
    final pink = Paint()..color = p.covers[0];

    void ear(double cx, double angle) {
      canvas.save();
      canvas.translate(cx, 17);
      canvas.rotate(angle);
      final r = Rect.fromCenter(center: Offset.zero, width: 13, height: 28);
      canvas.drawOval(r, face);
      canvas.drawOval(r, stroke);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 1), width: 5.6, height: 18),
        pink,
      );
      canvas.restore();
    }

    ear(23, -0.21);
    ear(41, 0.21);
    final head = Rect.fromCenter(
      center: const Offset(32, 41),
      width: 40,
      height: 34,
    );
    canvas.drawOval(head, face);
    canvas.drawOval(head, stroke);
    final ink = Paint()..color = p.text;
    canvas.drawCircle(const Offset(25, 39), 2.5, ink);
    canvas.drawCircle(const Offset(39, 39), 2.5, ink);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(20.5, 46), width: 7.2, height: 4.2),
      pink,
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(43.5, 46), width: 7.2, height: 4.2),
      pink,
    );
    final mouth = Path()
      ..moveTo(29, 45)
      ..quadraticBezierTo(32, 48, 35, 45);
    canvas.drawPath(
      mouth,
      Paint()
        ..color = p.text
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_BunnyPainter old) => old.p != p;
}

/// Capinha: a capa online quando existe; senão um degradê pastel com um desenho fofo.
class SongCover extends StatelessWidget {
  const SongCover({
    super.key,
    required this.colorIndex,
    required this.motif,
    this.size = 52,
    this.radius,
    this.thumbnail,
  });

  SongCover.forSong(Song s, {super.key, this.size = 52, this.radius})
    : colorIndex = s.coverColorIndex,
      motif = s.motif,
      thumbnail = s.thumbnail;

  final int colorIndex;
  final Motif motif;
  final double size;
  final double? radius;
  final String? thumbnail;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final r = BorderRadius.circular(radius ?? math.max(10, size / 5));
    final drawn = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(gradient: p.coverGradient(colorIndex)),
      alignment: Alignment.center,
      child: CustomPaint(
        size: Size.square(size * 0.62),
        painter: _MotifPainter(motif, p.motif.withValues(alpha: 0.92)),
      ),
    );
    return ClipRRect(
      borderRadius: r,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnail == null)
              drawn
            else
              Image.network(
                thumbnail!,
                fit: BoxFit.cover,
                cacheWidth: (size * 2.5).round(),
                frameBuilder: (_, child, frame, sync) =>
                    frame == null && !sync ? drawn : child,
                errorBuilder: (_, _, _) => drawn,
              ),
            // Brilho de vidro na capa.
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.center,
                    colors: [
                      Colors.white.withValues(alpha: 0.28),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Um desenhinho (coração, estrela, nuvem, lua ou cereja) usado como ícone.
class MotifIcon extends StatelessWidget {
  const MotifIcon(this.motif, {super.key, this.size = 26, this.color});
  final Motif motif;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _MotifPainter(motif, color ?? Colors.white),
  );
}

class _MotifPainter extends CustomPainter {
  _MotifPainter(this.motif, this.color);
  final Motif motif;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 40);
    final fill = Paint()..color = color;
    switch (motif) {
      case Motif.heart:
        canvas.drawPath(heartPath(), fill);
      case Motif.star:
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? 14.5 : 6.8;
          final a = -math.pi / 2 + i * math.pi / 5;
          final pt = Offset(20 + r * math.cos(a), 20.5 + r * math.sin(a));
          i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
        }
        canvas.drawPath(path..close(), fill);
      case Motif.cloud:
        final path = Path()
          ..moveTo(12, 29)
          ..arcToPoint(const Offset(11.4, 17), radius: const Radius.circular(6))
          ..arcToPoint(
            const Offset(27.8, 15),
            radius: const Radius.circular(8.5),
          )
          ..arcToPoint(const Offset(28, 29), radius: const Radius.circular(6.9))
          ..close();
        canvas.drawPath(path, fill);
      case Motif.moon:
        final path = Path()
          ..moveTo(26, 31)
          ..arcToPoint(
            const Offset(26, 9),
            radius: const Radius.circular(12),
            largeArc: true,
          )
          ..arcToPoint(
            const Offset(26, 31),
            radius: const Radius.circular(9.5),
            clockwise: false,
          )
          ..close();
        canvas.drawPath(path, fill);
      case Motif.cherry:
        canvas.drawCircle(const Offset(13, 27), 6, fill);
        canvas.drawCircle(const Offset(27, 25), 6, fill);
        final stem = Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round;
        canvas.drawPath(
          Path()
            ..moveTo(13, 21)
            ..quadraticBezierTo(16, 11, 25, 8)
            ..moveTo(27, 19)
            ..quadraticBezierTo(26, 12, 25, 8),
          stem,
        );
    }
  }

  @override
  bool shouldRepaint(_MotifPainter old) =>
      old.motif != motif || old.color != color;
}

Path heartPath() => Path()
  ..moveTo(20, 33)
  ..cubicTo(14, 29.5, 8, 24, 8, 17)
  ..arcToPoint(const Offset(20, 13.5), radius: const Radius.circular(6.5))
  ..arcToPoint(const Offset(32, 17), radius: const Radius.circular(6.5))
  ..cubicTo(32, 24, 26, 29.5, 20, 33)
  ..close();

/// Orelhinhas de coelho que espiam por trás da capa no player.
class BunnyEars extends StatelessWidget {
  const BunnyEars({super.key, this.width = 150});
  final double width;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(width, width * 70 / 150),
      painter: _EarsPainter(context.kp),
    );
  }
}

class _EarsPainter extends CustomPainter {
  _EarsPainter(this.p);
  final KawaiiPalette p;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 150);
    final face = Paint()..color = p.face;
    final stroke = Paint()
      ..color = p.text
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final pink = Paint()..color = p.covers[0];
    for (final (cx, a) in [(40.0, -0.244), (110.0, 0.244)]) {
      canvas.save();
      canvas.translate(cx, 45);
      canvas.rotate(a);
      final r = Rect.fromCenter(center: Offset.zero, width: 32, height: 76);
      canvas.drawOval(r, face);
      canvas.drawOval(r, stroke);
      canvas.drawOval(
        Rect.fromCenter(center: const Offset(0, 2), width: 14, height: 52),
        pink,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_EarsPainter old) => old.p != p;
}
