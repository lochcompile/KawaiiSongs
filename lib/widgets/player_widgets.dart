import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../screens/player_page.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'common.dart';
import 'doodle.dart';
import 'lyrics_view.dart';
import 'music_widgets.dart';

/// O navegador do app (para abrir o player de fora, pela notificação).
final appNavigator = GlobalKey<NavigatorState>();

/// A tela "Tocando agora" aberta (para não abrir duas).
Route<void>? _playerRoute;
bool get _playerOpen => _playerRoute?.isActive ?? false;

/// Tocaram na notificação da música: abre a tela "Tocando agora" (com a
/// letra), se ela ainda não estiver aberta.
///
/// Se o app ainda está abrindo (aberto pela própria notificação), espera
/// ele ficar pronto, por até uns 8 segundos.
void openPlayerFromNotification([int tries = 0]) {
  final ctx = appNavigator.currentContext;
  if (_playerOpen) return;
  if (ctx == null || ctx.read<PlayerService>().current == null) {
    if (tries < 40) {
      Timer(
        const Duration(milliseconds: 200),
        () => openPlayerFromNotification(tries + 1),
      );
    }
    return;
  }
  openPlayer(ctx);
}

void openPlayer(BuildContext context) {
  if (_playerOpen) return;
  final route = _playerRoute = PageRouteBuilder<void>(
    pageBuilder: (_, _, _) => const PlayerPage(),
    transitionsBuilder: (_, anim, _, child) => SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
      child: child,
    ),
    transitionDuration: const Duration(milliseconds: 420),
  );
  Navigator.of(context).push(route);
}

/// Arrastar para o lado troca de música, como no Spotify: para a esquerda
/// vem a próxima; para a direita, a anterior (ao contrário nos idiomas da
/// direita para a esquerda).
class SwipeToSkip extends StatefulWidget {
  const SwipeToSkip({super.key, required this.child});
  final Widget child;

  @override
  State<SwipeToSkip> createState() => _SwipeToSkipState();
}

class _SwipeToSkipState extends State<SwipeToSkip>
    with SingleTickerProviderStateMixin {
  double _dx = 0;
  double _from = 0;
  late final AnimationController _back =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 220),
      )..addListener(
        () => setState(
          () => _dx = _from * (1 - Curves.easeOutCubic.transform(_back.value)),
        ),
      );

  @override
  void dispose() {
    _back.dispose();
    super.dispose();
  }

  void _snapBack() {
    _from = _dx;
    _back.forward(from: 0);
  }

  void _end(DragEndDetails d) {
    final width = _width;
    final speed = d.primaryVelocity ?? 0;
    var go = 0;
    if (_dx < -width * 0.22 || speed < -700) go = 1;
    if (_dx > width * 0.22 || speed > 700) go = -1;
    if (Directionality.of(context) == TextDirection.rtl) go = -go;
    final player = context.read<PlayerService>();
    if (go == 1) player.next();
    if (go == -1) player.previous(restart: false);
    _snapBack();
  }

  double _width = 300;

  @override
  Widget build(BuildContext context) {
    final width = _width;
    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth.isFinite) _width = c.maxWidth;
        return _gestures(width);
      },
    );
  }

  Widget _gestures(double width) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _back.stop(),
      onHorizontalDragUpdate: (d) => setState(() => _dx += d.delta.dx),
      onHorizontalDragEnd: _end,
      onHorizontalDragCancel: _snapBack,
      child: Transform.translate(
        offset: Offset(_dx * 0.7, 0),
        child: Opacity(
          opacity: (1 - (_dx.abs() / width) * 0.6).clamp(0.4, 1.0),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Play/pausa redondo com orelhinhas de coelho que balançam enquanto toca;
/// vira uma rodinha enquanto a música online carrega.
class PlayPauseButton extends StatefulWidget {
  const PlayPauseButton({super.key, this.size = 60, this.iconSize = 30});
  final double size;
  final double iconSize;

  @override
  State<PlayPauseButton> createState() => _PlayPauseButtonState();
}

class _PlayPauseButtonState extends State<PlayPauseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ears = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void dispose() {
    _ears.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final label = player.isPlaying ? context.tr('Pausar') : context.tr('Tocar');
    if (player.isPlaying && motionOn(context)) {
      if (!_ears.isAnimating) _ears.repeat();
    } else if (_ears.isAnimating) {
      _ears.stop();
      _ears.value = 0;
    }
    final size = widget.size;
    final earW = size * 0.3, earH = size * 0.39;
    final shadow = [
      Shadow(color: p.ink.withValues(alpha: 0.6), offset: const Offset(0, 1)),
    ];
    return SizedBox.square(
      dimension: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Orelhinhas atrás do botão.
          AnimatedBuilder(
            animation: _ears,
            builder: (context, _) {
              final lift = -2 * math.sin(_ears.value * math.pi);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final left in [true, false])
                    Positioned(
                      top: -size * 0.28 + lift,
                      left: left ? size * 0.15 : null,
                      right: left ? null : size * 0.15,
                      child: Transform.rotate(
                        angle: left ? -0.24 : 0.24,
                        child: CustomPaint(
                          size: Size(earW, earH),
                          painter: _EarPainter(fill: p.accent, ink: p.ink),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          InkButton(
            label: label,
            size: Size.square(size),
            onPressed: player.current == null ? null : player.togglePlay,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: player.isLoading
                  ? SizedBox(
                      key: const ValueKey('loading'),
                      width: widget.iconSize * 0.7,
                      height: widget.iconSize * 0.7,
                      child: const CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      player.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      key: ValueKey(player.isPlaying),
                      size: widget.iconSize,
                      color: Colors.white,
                      shadows: shadow,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Uma orelhinha: arco por cima, aberta embaixo (fica escondida atrás do botão).
class _EarPainter extends CustomPainter {
  _EarPainter({required this.fill, required this.ink});
  final Color fill;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, w / 2)
      ..arcToPoint(Offset(w, w / 2), radius: Radius.circular(w / 2))
      ..lineTo(w, h);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_EarPainter old) => old.fill != fill || old.ink != ink;
}

/// Mini player do celular, acima da barra de navegação.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final s = player.current;
    if (s == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      child: Panel(
        radius: 20,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => openPlayer(context),
            child: Stack(
              children: [
                SwipeToSkip(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(7, 14, 9, 15),
                    child: Row(
                      children: [
                        SongCover.forSong(
                          s,
                          size: 46,
                          radius: 12,
                          bounce: player.isPlaying,
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: kStyle(14, weight: 900, color: p.text),
                              ),
                              Text(
                                s.artistIn(context),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: kStyle(12, weight: 700, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        const PlayPauseButton(size: 46, iconSize: 24),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 5,
                  child: _DottedProgress(value: player.progress),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DottedProgress extends StatelessWidget {
  const _DottedProgress({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return SizedBox(
      height: 4,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: DottedLinePainter(
                color: p.ink.withValues(alpha: 0.4),
                dot: 2,
                gap: 2,
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.ink,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SeekBar extends StatefulWidget {
  const SeekBar({super.key, this.compact = false});
  final bool compact;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  double? _dragging;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final total = player.duration;
    final value = _dragging ?? player.progress;
    final shown = _dragging != null ? total * _dragging! : player.position;
    final times = kStyle(11.5, weight: 900, color: p.muted);
    final slider = DottedSeekBar(
      value: value,
      bob: player.isPlaying,
      thumbSize: widget.compact ? 26 : 30,
      semanticValue: context.tr('{a} de {b}', {
        'a': formatDuration(shown),
        'b': formatDuration(total),
      }),
      onChanged: total == Duration.zero
          ? null
          : (v) => setState(() => _dragging = v),
      onChangeEnd: (v) {
        player.seek(total * v);
        setState(() => _dragging = null);
      },
    );
    if (widget.compact) {
      return Row(
        children: [
          Text(formatDuration(shown), style: times),
          const SizedBox(width: 10),
          Expanded(child: slider),
          const SizedBox(width: 10),
          Text(formatDuration(total), style: times),
        ],
      );
    }
    return Column(
      children: [
        slider,
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDuration(shown), style: times),
              Text(formatDuration(total), style: times),
            ],
          ),
        ),
      ],
    );
  }
}

/// Botãozinho redondo dos controles; quando ligado, ganha fundo e contorno.
class ToggleCircle extends StatelessWidget {
  const ToggleCircle({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.active = false,
    this.size = 42,
    this.iconSize = 24,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool active;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        toggled: active ? true : null,
        label: label,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? p.soft : Colors.transparent,
            border: Border.all(
              color: active ? p.ink : Colors.transparent,
              width: 2,
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: ExcludeSemantics(
                child: Icon(icon, size: iconSize, color: p.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TransportControls extends StatelessWidget {
  const TransportControls({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final repeatIcon = player.repeat == LoopMode.one
        ? Icons.repeat_one_rounded
        : Icons.repeat_rounded;
    final repeatLabel = switch (player.repeat) {
      LoopMode.off => context.tr('Repetir: desligado'),
      LoopMode.all => context.tr('Repetir: tudo'),
      LoopMode.one => context.tr('Repetir: esta música'),
    };
    final small = compact ? 36.0 : 42.0;
    final gap = SizedBox(width: compact ? 10 : 0);
    return Padding(
      // Espaço para as orelhinhas do botão de tocar.
      padding: EdgeInsets.only(top: compact ? 12 : 16),
      child: Row(
        mainAxisAlignment: compact
            ? MainAxisAlignment.center
            : MainAxisAlignment.spaceBetween,
        mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
        children: [
          ToggleCircle(
            icon: Icons.shuffle_rounded,
            label: player.shuffle
                ? context.tr('Aleatório: ligado')
                : context.tr('Aleatório: desligado'),
            active: player.shuffle,
            size: small,
            iconSize: compact ? 19 : 22,
            onPressed: player.toggleShuffle,
          ),
          gap,
          ToggleCircle(
            icon: Icons.skip_previous_rounded,
            label: context.tr('Anterior'),
            size: small,
            iconSize: compact ? 24 : 28,
            onPressed: player.previous,
          ),
          gap,
          compact
              ? const PlayPauseButton(size: 44, iconSize: 24)
              : const PlayPauseButton(),
          gap,
          ToggleCircle(
            icon: Icons.skip_next_rounded,
            label: context.tr('Próxima'),
            size: small,
            iconSize: compact ? 24 : 28,
            onPressed: player.next,
          ),
          gap,
          ToggleCircle(
            icon: repeatIcon,
            label: repeatLabel,
            active: player.repeat != LoopMode.off,
            size: small,
            iconSize: compact ? 19 : 22,
            onPressed: player.cycleRepeat,
          ),
        ],
      ),
    );
  }
}

IconData repeatIcon(RepeatChoice c) => switch (c) {
  RepeatChoice.radio => Icons.all_inclusive_rounded,
  RepeatChoice.stop => Icons.last_page_rounded,
  RepeatChoice.all => Icons.repeat_rounded,
  RepeatChoice.one => Icons.repeat_one_rounded,
};

String repeatName(BuildContext context, RepeatChoice c) => switch (c) {
  RepeatChoice.radio => context.tr('Seguir com parecidas'),
  RepeatChoice.stop => context.tr('Parar no fim'),
  RepeatChoice.all => context.tr('Repetir a fila'),
  RepeatChoice.one => context.tr('Repetir esta música'),
};

String repeatHint(BuildContext context, RepeatChoice c) => switch (c) {
  RepeatChoice.radio => context.tr(
    'Quando a fila acabar, continua com músicas parecidas.',
  ),
  RepeatChoice.stop => context.tr('Toca a fila uma vez e para.'),
  RepeatChoice.all => context.tr(
    'Quando a fila acabar, volta para a primeira.',
  ),
  RepeatChoice.one => context.tr('A mesma música, de novo e de novo.'),
};

/// Botãozinho que mostra a escolha de repetir (e abre as opções).
class RepeatChip extends StatelessWidget {
  const RepeatChip({super.key, this.compact = false});

  /// Só o ícone (barra do computador).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final choice = context.watch<PlayerService>().repeatChoice;
    final name = repeatName(context, choice);
    if (compact) {
      return ToggleCircle(
        icon: repeatIcon(choice),
        label: '${context.tr('Repetir ou seguir?')} $name',
        active: choice != RepeatChoice.radio,
        size: 38,
        iconSize: 20,
        onPressed: () => showRepeatChooser(context),
      );
    }
    return Semantics(
      button: true,
      label: '${context.tr('Repetir ou seguir?')} $name',
      excludeSemantics: true,
      child: Material(
        color: choice == RepeatChoice.radio ? p.surface : p.soft,
        shape: StadiumBorder(side: BorderSide(color: p.ink, width: 2)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => showRepeatChooser(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(repeatIcon(choice), size: 18, color: p.ink),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kStyle(13, weight: 800, color: p.text),
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, size: 18, color: p.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// As opções de repetir: seguir com parecidas, parar, repetir a fila ou a
/// música.
Future<void> showRepeatChooser(BuildContext context) async {
  final player = context.read<PlayerService>();
  final p = context.kp;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Critter(CritterKind.cat, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.tr('Repetir ou seguir?'),
                    style: kStyle(
                      20,
                      weight: 600,
                      display: true,
                      color: p.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final c in RepeatChoice.values)
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                selected: player.repeatChoice == c,
                selectedTileColor: p.soft,
                leading: Icon(repeatIcon(c), color: p.ink),
                title: Text(
                  repeatName(context, c),
                  style: kStyle(15, weight: 800, color: p.text),
                ),
                subtitle: Text(
                  repeatHint(context, c),
                  style: kStyle(12.5, weight: 600, color: p.muted),
                ),
                trailing: player.repeatChoice == c
                    ? Icon(Icons.check_circle_rounded, color: p.ink)
                    : null,
                onTap: () {
                  player.setRepeatChoice(c);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showSleepTimer(BuildContext context) async {
  final player = context.read<PlayerService>();
  final p = context.kp;
  await showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Bunny(size: 40),
                const SizedBox(width: 10),
                Text(
                  context.tr('Timer de soneca'),
                  style: kStyle(20, weight: 600, display: true, color: p.text),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final m in [5, 15, 30, 45, 60])
              ListTile(
                leading: Icon(Icons.bedtime_rounded, color: p.ink),
                title: Text(
                  context.tr('{n} minutos', {'n': m}),
                  style: kStyle(15, weight: 700, color: p.text),
                ),
                onTap: () {
                  player.setSleepTimer(m);
                  Navigator.pop(ctx);
                },
              ),
            if (player.sleepAt != null)
              ListTile(
                leading: Icon(Icons.alarm_off_rounded, color: p.ink),
                title: Text(
                  context.tr('Desligar timer'),
                  style: kStyle(15, weight: 700, color: p.text),
                ),
                onTap: () {
                  player.setSleepTimer(null);
                  Navigator.pop(ctx);
                },
              ),
          ],
        ),
      ),
    ),
  );
}

/// Barra do player na parte de baixo da versão Windows.
class DesktopPlayerBar extends StatelessWidget {
  const DesktopPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final s = player.current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Panel(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: s == null
                  ? Row(
                      children: [
                        const Bunny(size: 44),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            context.tr('Escolha uma música fofa!'),
                            style: kStyle(14, weight: 800, color: p.muted),
                          ),
                        ),
                      ],
                    )
                  : InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => openPlayer(context),
                      child: Row(
                        children: [
                          SongCover.forSong(
                            s,
                            size: 46,
                            radius: 12,
                            bounce: player.isPlaying,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  s.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(14, weight: 900, color: p.text),
                                ),
                                Text(
                                  s.artistIn(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(
                                    12,
                                    weight: 700,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          RoundIconButton(
                            icon: lib.isLiked(s)
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            label: lib.isLiked(s)
                                ? context.tr('Descurtir')
                                : context.tr('Curtir'),
                            color: lib.isLiked(s) ? p.accent : p.muted,
                            iconSize: 22,
                            onPressed: () => lib.toggleLike(s),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              flex: 4,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TransportControls(compact: true),
                  SeekBar(compact: true),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (s != null)
                    RoundIconButton(
                      icon: Icons.lyrics_rounded,
                      label: context.tr('Letra'),
                      iconSize: 20,
                      onPressed: () => openLyrics(context),
                    ),
                  const RepeatChip(compact: true),
                  const SizedBox(width: 4),
                  ToggleCircle(
                    icon: Icons.bedtime_rounded,
                    label: context.tr('Timer de soneca'),
                    active: player.sleepAt != null,
                    size: 38,
                    iconSize: 20,
                    onPressed: () => showSleepTimer(context),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.volume_up_rounded,
                    color: p.ink,
                    size: 22,
                    semanticLabel: context.tr('Volume'),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 110,
                    child: InkLevelBar(
                      value: player.volume,
                      semanticValue: context.tr('Volume {n}%', {
                        'n': (player.volume * 100).round(),
                      }),
                      onChanged: player.setVolume,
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

/// Janelinha "Tocando agora" à direita na versão Windows.
class NowPlayingPanel extends StatelessWidget {
  const NowPlayingPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final s = player.current;
    final upNext = player.index >= 0
        ? player.queue.skip(player.index + 1).take(6).toList()
        : const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
      child: SizedBox(
        width: 290,
        child: Panel(
          child: Column(
            children: [
              WindowBar(
                title: context.tr('tocando agora'),
                icon: Doodle.note,
                buttons: [WinGlyph.minimize, WinGlyph.close],
              ),
              Expanded(
                child: s == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Critter(CritterKind.cat, size: 64),
                              const SizedBox(height: 10),
                              Text(
                                context.tr(
                                  'Nada tocando ainda.\nQue tal buscar algo no Spotify?',
                                ),
                                textAlign: TextAlign.center,
                                style: kStyle(14, weight: 800, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(14, 18, 14, 10),
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Polaroid(
                              width: double.infinity,
                              photoHeight: 150,
                              angle: 0.026,
                              twoTapes: true,
                              big: true,
                              caption: s.title,
                              photo: SongPhoto(
                                song: s,
                                critterSize: 96,
                                bounce: player.isPlaying,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            s.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: kStyle(
                              18,
                              weight: 600,
                              display: true,
                              color: p.text,
                            ),
                          ),
                          ArtistLink(
                            song: s,
                            style: kStyle(13, weight: 800, color: p.muted),
                          ),
                          const DashedDivider(),
                          const LyricsCard(compact: true),
                          if (upNext.isNotEmpty) ...[
                            const DashedDivider(height: 22),
                            Text(
                              context.tr('A seguir'),
                              style: kStyle(
                                14,
                                weight: 600,
                                display: true,
                                color: p.ink,
                              ),
                            ),
                            const SizedBox(height: 6),
                            for (final (i, n) in upNext.indexed)
                              InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () =>
                                    player.jumpTo(player.index + 1 + i),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      SongCover.forSong(
                                        n,
                                        size: 36,
                                        radius: 10,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          n.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: kStyle(
                                            13.5,
                                            weight: 800,
                                            color: p.text,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
