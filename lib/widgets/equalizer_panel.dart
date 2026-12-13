import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/equalizer_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'common.dart';
import 'doodle.dart';

/// "60", "230", "3,6k", "14k".
String formatHz(double hz) {
  if (hz < 1000) return hz.round().toString();
  final k = hz / 1000;
  return k >= 10 || k == k.roundToDouble()
      ? '${k.round()}k'
      : '${k.toStringAsFixed(1)}k';
}

/// Janelinha do equalizador: liga/desliga, jeitos prontos e uma barrinha
/// por faixa.
class EqualizerPanel extends StatelessWidget {
  const EqualizerPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final eq = context.watch<EqualizerService>();

    if (!eq.supported) {
      return WindowPanel(
        title: context.tr('equalizador'),
        icon: Doodle.note,
        buttons: const [WinGlyph.close],
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              const Critter(CritterKind.bear, size: 46),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  eq.failed
                      ? context.tr(
                          'Este celular não deixou usar o equalizador. A '
                          'música continua tocando normalmente.',
                        )
                      : context.tr(
                          'Por enquanto o equalizador funciona no Android. No '
                          'Windows, dá para usar o do sistema (Configurações → Som).',
                        ),
                  style: kStyle(13.5, weight: 700, color: p.muted),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return WindowPanel(
      title: context.tr('equalizador'),
      icon: Doodle.note,
      buttons: const [WinGlyph.minimize, WinGlyph.close],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Critter(CritterKind.bunny, size: 40, bounce: eq.enabled),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    eq.enabled
                        ? context.tr('Ligado')
                        : context.tr('Desligado (som original)'),
                    style: kStyle(15, weight: 900, color: p.text),
                  ),
                ),
                Switch(
                  value: eq.enabled,
                  onChanged: eq.setEnabled,
                  activeThumbColor: p.onAccent,
                  activeTrackColor: p.accent,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                for (final pr in EqPreset.all)
                  KawaiiChip(
                    label: context.tr(pr.name),
                    selected: eq.enabled && eq.preset == pr.id,
                    onTap: () => eq.usePreset(pr.id),
                  ),
                if (eq.preset == EqPreset.custom)
                  KawaiiChip(
                    label: context.tr('Do meu jeito'),
                    icon: Icons.tune_rounded,
                    selected: eq.enabled,
                    onTap: () => eq.setEnabled(true),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 250),
              opacity: eq.enabled ? 1 : 0.45,
              child: SizedBox(
                height: 190,
                child: Row(
                  children: [
                    for (final (i, b) in eq.bands.indexed)
                      Expanded(
                        child: _BandSlider(
                          label: formatHz(b.centerHz),
                          value: eq.gains[i],
                          min: eq.minDb,
                          max: eq.maxDb,
                          onChanged: (v) => eq.setGain(i, v),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (!eq.ready) ...[
              const SizedBox(height: 8),
              Text(
                context.tr(
                  'As faixas do seu celular aparecem quando a primeira música tocar.',
                ),
                textAlign: TextAlign.center,
                style: kStyle(12, weight: 700, color: p.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Barrinha em pé: arrastar para cima aumenta.
class _BandSlider extends StatelessWidget {
  const _BandSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final db = value.round();
    return Column(
      children: [
        Text(
          db > 0 ? '+$db' : '$db',
          style: kStyle(11.5, weight: 900, color: p.ink),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: LayoutBuilder(
            builder: (context, c) {
              void update(double dy) {
                final t = (1 - dy / c.maxHeight).clamp(0.0, 1.0);
                // Encaixa no 0 e em números inteiros.
                onChanged((min + (max - min) * t).roundToDouble());
              }

              return Semantics(
                slider: true,
                label: '$label Hz',
                value: '$db dB',
                increasedValue: '${(db + 1).clamp(min, max).round()} dB',
                decreasedValue: '${(db - 1).clamp(min, max).round()} dB',
                onIncrease: () => onChanged((value + 1).clamp(min, max)),
                onDecrease: () => onChanged((value - 1).clamp(min, max)),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (d) => update(d.localPosition.dy),
                  onTapDown: (d) => update(d.localPosition.dy),
                  child: CustomPaint(
                    size: Size(c.maxWidth, c.maxHeight),
                    painter: _BandPainter(
                      t: ((value - min) / (max - min)).clamp(0.0, 1.0),
                      zero: ((0 - min) / (max - min)).clamp(0.0, 1.0),
                      ink: p.ink,
                      fill: p.accent,
                      knob: p.paper,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: kStyle(11, weight: 800, color: p.muted)),
      ],
    );
  }
}

class _BandPainter extends CustomPainter {
  _BandPainter({
    required this.t,
    required this.zero,
    required this.ink,
    required this.fill,
    required this.knob,
  });
  final double t;
  final double zero;
  final Color ink;
  final Color fill;
  final Color knob;

  @override
  void paint(Canvas canvas, Size size) {
    const r = 10.0;
    final x = size.width / 2;
    final top = r, bottom = size.height - r;
    double yOf(double v) => bottom - (bottom - top) * v;

    // Trilho pontilhado.
    final dots = Paint()..color = ink.withValues(alpha: 0.35);
    for (var y = top; y <= bottom; y += 7) {
      canvas.drawCircle(Offset(x, y), 1.6, dots);
    }
    // Do zero até o valor, uma faixa colorida com contorno.
    final y0 = yOf(zero), y1 = yOf(t);
    final bar = RRect.fromRectAndRadius(
      Rect.fromLTRB(x - 5, y0 < y1 ? y0 : y1, x + 5, y0 < y1 ? y1 : y0),
      const Radius.circular(5),
    );
    canvas.drawRRect(bar, Paint()..color = fill);
    canvas.drawRRect(
      bar,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    // Risquinho do zero.
    canvas.drawLine(
      Offset(x - 9, y0),
      Offset(x + 9, y0),
      Paint()
        ..color = ink
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
    // Bolinha de puxar.
    canvas.drawCircle(
      Offset(x + 1.5, y1 + 2),
      r,
      Paint()..color = ink.withValues(alpha: 0.25),
    );
    canvas.drawCircle(Offset(x, y1), r, Paint()..color = knob);
    canvas.drawCircle(
      Offset(x, y1),
      r,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(_BandPainter old) =>
      old.t != t || old.zero != zero || old.ink != ink || old.fill != fill;
}

/// Abre o equalizador por cima da tela (do player).
Future<void> showEqualizerSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (ctx) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: SingleChildScrollView(child: const EqualizerPanel()),
    ),
  ),
);
