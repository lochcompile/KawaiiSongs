import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import '../theme/kawaii_theme.dart';
import 'doodle.dart';

/// Os bichinhos do KawaiiSongs (desenhos originais, em traço).
enum CritterKind {
  bunny('coelhinha'),
  cat('gatinho'),
  bear('ursinho'),
  panda('pandinha'),
  chick('pintinho'),
  unicorn('unicórnio'),
  dragon('dragãozinho'),
  bat('morceguinho'),
  owl('corujinha'),
  hoodBunny('coelhinha de capuz'),
  frog('sapinho');

  const CritterKind(this.label);
  final String label;

  /// Cada capinha ganha um bichinho, de acordo com o desenho dela.
  static CritterKind forMotif(Motif m) => switch (m) {
    Motif.heart => bunny,
    Motif.star => cat,
    Motif.cloud => bear,
    Motif.moon => panda,
    Motif.cherry => chick,
  };
}

/// Um bichinho em traço que pisca e mexe as orelhas de vez em quando.
/// Com [bounce], ele também pula no ritmo (enquanto a música toca).
class Critter extends StatefulWidget {
  const Critter(
    this.kind, {
    super.key,
    this.size = 40,
    this.bounce = false,
    this.semanticLabel,
  });

  final CritterKind kind;
  final double size;
  final bool bounce;
  final String? semanticLabel;

  @override
  State<Critter> createState() => _CritterState();
}

int _critterSeed = 0;

class _CritterState extends State<Critter> with SingleTickerProviderStateMixin {
  // 17 s = 5 piscadas e 5 balançadas de orelha, cada bichinho com o seu atraso.
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 17),
  );
  final double _delay = ((_critterSeed++) % 7) * 0.6;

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
    final moving = motionOn(context);
    Widget art = AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final secs = _c.value * 17 + _delay;
        final bounce = widget.bounce && moving
            ? math.sin((secs % 1.2) / 1.2 * math.pi)
            : 0.0;
        return Transform.translate(
          offset: Offset(0, -widget.size * 0.07 * bounce),
          child: Transform.rotate(
            angle: -0.05 * bounce,
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: CritterPainter(
                widget.kind,
                ink: p.ink,
                face: p.face,
                hood: p.hood,
                charm: p.charm,
                blink: moving ? _blink((secs % 5) / 5) : 1,
                ear: moving ? _wiggle((secs % 3.4) / 3.4) : 0,
              ),
            ),
          ),
        );
      },
    );
    final label = widget.semanticLabel;
    return label == null
        ? ExcludeSemantics(child: art)
        : Semantics(label: label, image: true, child: art);
  }

  /// Altura dos olhos (1 = abertos), fecha rapidinho em 96% do ciclo.
  static double _blink(double t) {
    if (t < 0.93) return 1;
    final k = t < 0.96 ? (t - 0.93) / 0.03 : 1 - (t - 0.96) / 0.04;
    return 1 - 0.88 * k.clamp(0.0, 1.0);
  }

  /// Ângulo das orelhas em radianos.
  static double _wiggle(double t) {
    const a = -6 * math.pi / 180, b = 5 * math.pi / 180;
    double ease(double x) => Curves.easeInOut.transform(x.clamp(0.0, 1.0));
    if (t < 0.7) return 0;
    if (t < 0.78) return a * ease((t - 0.7) / 0.08);
    if (t < 0.86) return a + (b - a) * ease((t - 0.78) / 0.08);
    return b * (1 - ease((t - 0.86) / 0.14));
  }
}

/// Desenha um bichinho numa caixa de 48×48 (escalada para o tamanho pedido).
class CritterPainter extends CustomPainter {
  CritterPainter(
    this.kind, {
    required this.ink,
    required this.face,
    this.hood,
    this.charm,
    this.blink = 1,
    this.ear = 0,
  });

  final CritterKind kind;
  final Color ink;
  final Color face;
  final Color? hood;
  final Color? charm;
  final double blink;
  final double ear;

  static const _dark = KawaiiPalette.eye;
  static const _chickHead = Color(0xFFFFF1B5);
  static const _beak = Color(0xFFFFB259);
  static const _horn = Color(0xFFFFE89A);
  static const _owlRing = Color(0xFFFFE9C2);
  static const _flowerMiddle = Color(0xFFFFD45C);
  static const _mane = [
    Color(0xFFFFB3CF),
    Color(0xFFFFD9A8),
    Color(0xFFFFF1A0),
    Color(0xFFBFEFCB),
    Color(0xFFB8DCFF),
    Color(0xFFD9C4FF),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 48);
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.3
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final fill = Paint()..color = face;
    final blush = Paint()..color = KawaiiPalette.blush.withValues(alpha: 0.75);

    void shape(Path path) {
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }

    void ears(Offset pivot, void Function() draw) {
      canvas.save();
      canvas.translate(pivot.dx, pivot.dy);
      canvas.rotate(ear);
      canvas.translate(-pivot.dx, -pivot.dy);
      draw();
      canvas.restore();
    }

    Path oval(double cx, double cy, double rx, double ry) => Path()
      ..addOval(
        Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2),
      );
    Path tri(List<Offset> pts) => Path()..addPolygon(pts, true);

    var head = oval(24, 31, 16, 13);
    switch (kind) {
      case CritterKind.bunny:
        ears(const Offset(24, 22), () {
          shape(
            Path()
              ..moveTo(16, 22)
              ..cubicTo(11, 11, 12, 2, 17, 2)
              ..cubicTo(22, 2, 22, 12, 21, 22),
          );
          shape(
            Path()
              ..moveTo(32, 22)
              ..cubicTo(37, 11, 36, 2, 31, 2)
              ..cubicTo(26, 2, 26, 12, 27, 22),
          );
          canvas.drawPath(
            Path()
              ..moveTo(17, 17)
              ..cubicTo(15, 11, 15.5, 7, 17.5, 6),
            blush,
          );
          canvas.drawPath(
            Path()
              ..moveTo(31, 17)
              ..cubicTo(33, 11, 32.5, 7, 30.5, 6),
            blush,
          );
        });
      case CritterKind.hoodBunny:
        final hoodFill = Paint()..color = hood ?? ink;
        ears(const Offset(24, 22), () {
          for (final ear in [
            Path()
              ..moveTo(15, 23)
              ..cubicTo(9, 12, 10, 3, 15.5, 3)
              ..cubicTo(21, 3, 22, 13, 21, 22),
            Path()
              ..moveTo(33, 23)
              ..cubicTo(39, 12, 38, 3, 32.5, 3)
              ..cubicTo(27, 3, 26, 13, 27, 22),
          ]) {
            canvas.drawPath(ear, hoodFill);
            canvas.drawPath(ear, stroke);
          }
        });
      case CritterKind.frog:
        head = oval(24, 31, 17.5, 12.5);
        // Os montinhos dos olhos, no alto da cabeça.
        ears(const Offset(24, 24), () {
          for (final x in [15.0, 33.0]) {
            shape(oval(x, 18, 6.8, 6.6));
          }
        });
      case CritterKind.cat:
        ears(const Offset(24, 27), () {
          shape(tri(const [Offset(10, 27), Offset(11, 11), Offset(21, 19)]));
          shape(tri(const [Offset(38, 27), Offset(37, 11), Offset(27, 19)]));
          canvas.drawPath(
            tri(const [Offset(13, 21), Offset(13.5, 15), Offset(17.5, 18)]),
            blush,
          );
          canvas.drawPath(
            tri(const [Offset(35, 21), Offset(34.5, 15), Offset(30.5, 18)]),
            blush,
          );
        });
      case CritterKind.bear:
        ears(const Offset(24, 26), () {
          for (final x in [12.0, 36.0]) {
            shape(oval(x, 20, 6, 6));
            canvas.drawCircle(Offset(x, 20), 2.6, blush);
          }
        });
      case CritterKind.panda:
        ears(const Offset(24, 26), () {
          for (final x in [12.0, 36.0]) {
            final e = oval(x, 20, 6, 6);
            canvas.drawPath(e, Paint()..color = _dark);
            canvas.drawPath(e, stroke..strokeWidth = 2);
            stroke.strokeWidth = 2.3;
          }
        });
      case CritterKind.unicorn:
        ears(const Offset(24, 27), () {
          // Orelhinhas pontudas e arredondadas.
          shape(
            Path()
              ..moveTo(10, 26)
              ..quadraticBezierTo(9, 15, 14, 12)
              ..quadraticBezierTo(19, 16, 20, 21),
          );
          shape(
            Path()
              ..moveTo(38, 26)
              ..quadraticBezierTo(39, 15, 34, 12)
              ..quadraticBezierTo(29, 16, 28, 21),
          );
          canvas.drawPath(
            tri(const [Offset(12.5, 22), Offset(14.2, 15.5), Offset(17, 20)]),
            blush,
          );
          canvas.drawPath(
            tri(const [Offset(35.5, 22), Offset(33.8, 15.5), Offset(31, 20)]),
            blush,
          );
        });
        // O chifre dourado, com listrinhas.
        final horn = tri(const [
          Offset(20.5, 19),
          Offset(24, 2.5),
          Offset(27.5, 19),
        ]);
        canvas.drawPath(horn, Paint()..color = _horn);
        canvas.drawPath(horn, stroke);
        canvas.drawPath(
          Path()
            ..moveTo(21.8, 14)
            ..lineTo(26.2, 12)
            ..moveTo(22.8, 9.5)
            ..lineTo(25.3, 8.3),
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..strokeCap = StrokeCap.round,
        );
      case CritterKind.dragon:
        // Asinhas dos lados (batem junto com as orelhas).
        ears(const Offset(24, 30), () {
          for (final m in [1.0, -1.0]) {
            double x(double v) => m > 0 ? v : 48 - v;
            shape(
              Path()
                ..moveTo(x(10), 27)
                ..lineTo(x(1.5), 22)
                ..quadraticBezierTo(x(4), 26.5, x(2.5), 30)
                ..quadraticBezierTo(x(5.5), 30, x(4.5), 34.5)
                ..quadraticBezierTo(x(7.5), 34, x(9.5), 37),
            );
          }
        });
        // Chifrinhos dourados, curvados para trás.
        for (final m in [1.0, -1.0]) {
          double x(double v) => m > 0 ? v : 48 - v;
          final horn = Path()
            ..moveTo(x(14), 22)
            ..quadraticBezierTo(x(11), 14, x(13.5), 8)
            ..quadraticBezierTo(x(16), 15, x(20), 19);
          canvas.drawPath(horn, Paint()..color = _horn);
          canvas.drawPath(horn, stroke);
        }
      case CritterKind.bat:
        ears(const Offset(24, 27), () {
          shape(tri(const [Offset(9, 28), Offset(5, 5), Offset(21, 19)]));
          shape(tri(const [Offset(39, 28), Offset(43, 5), Offset(27, 19)]));
          canvas.drawPath(
            tri(const [Offset(11.5, 22), Offset(8.5, 11), Offset(17, 19)]),
            blush,
          );
          canvas.drawPath(
            tri(const [Offset(36.5, 22), Offset(39.5, 11), Offset(31, 19)]),
            blush,
          );
        });
      case CritterKind.owl:
        head = oval(24, 30, 17, 14.5);
        ears(const Offset(24, 22), () {
          shape(tri(const [Offset(9, 24), Offset(10, 11), Offset(19, 18)]));
          shape(tri(const [Offset(39, 24), Offset(38, 11), Offset(29, 18)]));
        });
      case CritterKind.chick:
        head = oval(24, 30, 16, 14);
        ears(const Offset(25, 17), () {
          canvas.drawPath(
            Path()
              ..moveTo(22, 17)
              ..cubicTo(22, 12, 25, 11, 25, 15)
              ..moveTo(25, 16)
              ..cubicTo(26, 12, 29, 12, 28, 16),
            stroke,
          );
        });
    }

    // Cabeça.
    if (kind == CritterKind.chick) {
      canvas.drawPath(head, Paint()..color = _chickHead);
      canvas.drawPath(head, stroke);
    } else {
      shape(head);
    }
    if (kind == CritterKind.frog) {
      for (final x in [15.0, 33.0]) {
        canvas.drawCircle(Offset(x, 17.5), 4.4, Paint()..color = Colors.white);
        canvas.drawCircle(Offset(x, 17.5), 4.4, stroke..strokeWidth = 1.5);
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(x + (x < 24 ? 0.6 : -0.6), 18),
            width: 3.4,
            height: 4.4 * blink,
          ),
          Paint()..color = _dark,
        );
      }
      stroke.strokeWidth = 2.3;
    }
    if (kind == CritterKind.hoodBunny) {
      // O capuz cobre o alto da cabeça.
      final edge = Path()
        ..moveTo(0, 30)
        ..quadraticBezierTo(24, 20, 48, 30);
      canvas.save();
      canvas.clipPath(head);
      canvas.drawPath(
        Path.from(edge)
          ..lineTo(48, 0)
          ..lineTo(0, 0)
          ..close(),
        Paint()..color = hood ?? ink,
      );
      canvas.drawPath(edge, stroke);
      canvas.restore();
      canvas.drawPath(head, stroke);
      // Florzinha no capuz.
      const c = Offset(32.5, 22.5);
      final petal = Paint()..color = charm ?? Colors.white;
      for (var i = 0; i < 5; i++) {
        final a = i * 2 * math.pi / 5 - math.pi / 2;
        canvas.drawCircle(
          c + Offset(math.cos(a), math.sin(a)) * 2.1,
          1.6,
          petal,
        );
      }
      canvas.drawCircle(c, 1.2, Paint()..color = _flowerMiddle);
    }
    if (kind == CritterKind.unicorn) {
      // A franjinha de arco-íris.
      for (final (i, (x, y)) in const [
        (14.5, 21.5),
        (18.5, 19.2),
        (23.0, 18.4),
        (27.5, 18.8),
        (31.5, 20.6),
      ].indexed) {
        final puff = oval(x, y, 3.6, 3.4);
        canvas.drawPath(puff, Paint()..color = _mane[i]);
        canvas.drawPath(puff, stroke..strokeWidth = 1.6);
      }
      stroke.strokeWidth = 2.3;
    }
    if (kind == CritterKind.owl) {
      // Os óculos de penas em volta dos olhos.
      for (final x in [18.0, 30.0]) {
        canvas.drawCircle(Offset(x, 30.5), 5.4, Paint()..color = _owlRing);
        canvas.drawCircle(Offset(x, 30.5), 5.4, stroke..strokeWidth = 1.5);
      }
      stroke.strokeWidth = 2.3;
    }
    if (kind == CritterKind.panda) {
      for (final (x, a) in [(17.5, -20.0), (30.5, 20.0)]) {
        canvas.save();
        canvas.translate(x, 31);
        canvas.rotate(a * math.pi / 180);
        canvas.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 8.4, height: 7.2),
          Paint()..color = _dark,
        );
        canvas.restore();
      }
    }
    if (kind == CritterKind.chick || kind == CritterKind.owl) {
      final beak = tri(const [
        Offset(22, 34),
        Offset(24, 36.6),
        Offset(26, 34),
      ]);
      canvas.drawPath(beak, Paint()..color = _beak);
      canvas.drawPath(
        beak,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..strokeJoin = StrokeJoin.round,
      );
    }

    // Bochechas, olhos e boquinha.
    for (final x in [14.0, 34.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, 34.5), width: 6.4, height: 3.8),
        blush,
      );
    }
    // Num rostinho escuro (o dragãozinho preto), os olhos ficam claros.
    final darkFace = face.computeLuminance() < 0.12;
    final eyeColor =
        kind == CritterKind.panda || (darkFace && kind != CritterKind.owl)
        ? Colors.white
        : _dark;
    final eye = Paint()..color = eyeColor;
    for (final x
        in kind == CritterKind.frog ? const <double>[] : [18.0, 30.0]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(x, 30.5),
          width: 3.8,
          height: 4.8 * blink,
        ),
        eye,
      );
    }
    if (kind == CritterKind.bat) {
      // Dentinhos.
      for (final x in [21.8, 26.2]) {
        final fang = tri([
          Offset(x - 0.9, 35.4),
          Offset(x, 38),
          Offset(x + 0.9, 35.4),
        ]);
        canvas.drawPath(fang, Paint()..color = Colors.white);
        canvas.drawPath(
          fang,
          Paint()
            ..color = _dark
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..strokeJoin = StrokeJoin.round,
        );
      }
    }
    if (kind == CritterKind.frog) {
      // Sorrisão de sapinho.
      canvas.drawPath(
        Path()
          ..moveTo(18, 34)
          ..quadraticBezierTo(24, 39.5, 30, 34),
        Paint()
          ..color = _dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    } else if (kind != CritterKind.chick && kind != CritterKind.owl) {
      canvas.drawPath(
        Path()
          ..moveTo(21, 35)
          ..quadraticBezierTo(22.5, 36.8, 24, 35)
          ..quadraticBezierTo(25.5, 36.8, 27, 35),
        Paint()
          ..color = darkFace ? Colors.white : _dark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CritterPainter old) =>
      old.kind != kind ||
      old.ink != ink ||
      old.face != face ||
      old.hood != hood ||
      old.charm != charm ||
      old.blink != blink ||
      old.ear != ear;
}

/// A coelhinha mascote do KawaiiSongs.
class Bunny extends StatelessWidget {
  const Bunny({super.key, this.size = 40, this.bounce = false});

  final double size;

  /// Quando true, a coelhinha pula no ritmo (usado enquanto toca música).
  final bool bounce;

  @override
  Widget build(BuildContext context) => Critter(
    CritterKind.bunny,
    size: size,
    bounce: bounce,
    semanticLabel: bounce && motionOn(context)
        ? context.tr('Coelhinha dançando')
        : context.tr('Coelhinha do KawaiiSongs'),
  );
}

/// Bichinhos espiando por cima de uma caixa (use dentro de um Stack, com
/// Positioned).
class PeekingCritters extends StatelessWidget {
  const PeekingCritters(this.kinds, {super.key, this.size = 40});
  final List<CritterKind> kinds;
  final double size;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final k in kinds)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Critter(k, size: size),
          ),
      ],
    ),
  );
}

/// Capinha: a capa online quando existe; senão um bichinho em traço num
/// fundo pastel.
class SongCover extends StatelessWidget {
  const SongCover({
    super.key,
    required this.colorIndex,
    required this.motif,
    this.size = 52,
    this.radius,
    this.thumbnail,
    this.border = true,
    this.bounce = false,
  });

  SongCover.forSong(
    Song s, {
    super.key,
    this.size = 52,
    this.radius,
    this.border = true,
    this.bounce = false,
  }) : colorIndex = s.coverColorIndex,
       motif = s.motif,
       thumbnail = s.thumbnail;

  final int colorIndex;
  final Motif motif;
  final double size;
  final double? radius;
  final String? thumbnail;
  final bool border;
  final bool bounce;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final r = BorderRadius.circular(radius ?? math.max(8, size / 4));
    final drawn = ColoredBox(
      color: p.cover(colorIndex),
      child: Center(
        child: Critter(
          CritterKind.forMotif(motif),
          size: size * 0.8,
          bounce: bounce,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(borderRadius: r),
      foregroundDecoration: border
          ? BoxDecoration(
              borderRadius: r,
              border: Border.all(color: p.ink, width: 2),
            )
          : null,
      clipBehavior: Clip.antiAlias,
      child: thumbnail == null
          ? drawn
          : Image.network(
              thumbnail!,
              fit: BoxFit.cover,
              cacheWidth: (size * 2.5).round(),
              frameBuilder: (_, child, frame, sync) =>
                  frame == null && !sync ? drawn : child,
              errorBuilder: (_, _, _) => drawn,
            ),
    );
  }
}

/// A "foto" de uma música para as polaroides: preenche o espaço todo, com a
/// capa online ou com o bichinho dela num fundo pastel.
class SongPhoto extends StatelessWidget {
  const SongPhoto({
    super.key,
    required this.song,
    this.critterSize = 110,
    this.bounce = false,
  });

  final Song song;
  final double critterSize;
  final bool bounce;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final drawn = ColoredBox(
      color: p.cover(song.coverColorIndex),
      child: Center(
        child: Critter(
          CritterKind.forMotif(song.motif),
          size: critterSize,
          bounce: bounce,
        ),
      ),
    );
    final thumb = song.thumbnail;
    if (thumb == null) return SizedBox.expand(child: drawn);
    return SizedBox.expand(
      child: Image.network(
        thumb,
        fit: BoxFit.cover,
        frameBuilder: (_, child, frame, sync) =>
            frame == null && !sync ? drawn : child,
        errorBuilder: (_, _, _) => drawn,
      ),
    );
  }
}
