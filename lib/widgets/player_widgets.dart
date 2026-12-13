import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../screens/player_page.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'common.dart';
import 'glass.dart';

void openPlayer(BuildContext context) {
  Navigator.of(context).push(
    PageRouteBuilder(
      pageBuilder: (_, _, _) => const PlayerPage(),
      transitionsBuilder: (_, anim, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
        child: child,
      ),
      transitionDuration: const Duration(milliseconds: 420),
    ),
  );
}

/// Play/pausa em degradê com brilho; vira uma rodinha enquanto a música online carrega.
class PlayPauseButton extends StatelessWidget {
  const PlayPauseButton({
    super.key,
    this.size = 80,
    this.radius = 30,
    this.iconSize = 38,
  });
  final double size;
  final double radius;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final label = player.isPlaying ? 'Pausar' : 'Tocar';
    return GradientButton(
      label: label,
      size: Size.square(size),
      radius: radius,
      onPressed: player.current == null ? null : player.togglePlay,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
        child: player.isLoading
            ? SizedBox(
                key: const ValueKey('loading'),
                width: iconSize * 0.7,
                height: iconSize * 0.7,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: p.onAccent,
                ),
              )
            : Icon(
                player.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                key: ValueKey(player.isPlaying),
                size: iconSize,
                color: p.onAccent,
              ),
      ),
    );
  }
}

/// Mini player de vidro do celular, acima da barra de navegação.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final s = player.current;
    if (s == null) return const SizedBox.shrink();
    final liked = lib.isLiked(s);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Glass(
        radius: 26,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => openPlayer(context),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Row(
                    children: [
                      SongCover.forSong(s, size: 44, radius: 14),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(14, weight: 800, color: p.text),
                            ),
                            Text(
                              s.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(12, weight: 600, color: p.muted),
                            ),
                          ],
                        ),
                      ),
                      RoundIconButton(
                        icon: liked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        label: liked ? 'Descurtir' : 'Curtir',
                        color: liked ? p.accent : p.muted,
                        iconSize: 20,
                        onPressed: () => lib.toggleLike(s),
                      ),
                      const PlayPauseButton(size: 44, radius: 44, iconSize: 24),
                    ],
                  ),
                ),
                _GradientProgress(value: player.progress),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GradientProgress extends StatelessWidget {
  const _GradientProgress({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return SizedBox(
      height: 3,
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0),
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: p.accentGradient),
          ),
        ),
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
    final times = kStyle(12, weight: 700, color: p.muted);
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: widget.compact ? 6 : 8,
        thumbShape: RoundSliderThumbShape(
          enabledThumbRadius: widget.compact ? 7 : 10,
        ),
        inactiveTrackColor: p.glass,
      ),
      child: Slider(
        value: value,
        semanticFormatterCallback: (_) =>
            '${formatDuration(shown)} de ${formatDuration(total)}',
        onChanged: total == Duration.zero
            ? null
            : (v) => setState(() => _dragging = v),
        onChangeEnd: (v) {
          player.seek(total * v);
          setState(() => _dragging = null);
        },
      ),
    );
    if (widget.compact) {
      return Row(
        children: [
          Text(formatDuration(shown), style: times),
          Expanded(child: slider),
          Text(formatDuration(total), style: times),
        ],
      );
    }
    return Column(
      children: [
        slider,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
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

class TransportControls extends StatelessWidget {
  const TransportControls({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final repeatIcon = player.repeat == LoopMode.one
        ? Icons.repeat_one_rounded
        : Icons.repeat_rounded;
    final repeatLabel = switch (player.repeat) {
      LoopMode.off => 'Repetir: desligado',
      LoopMode.all => 'Repetir: tudo',
      LoopMode.one => 'Repetir: esta música',
    };
    final big = compact ? 44.0 : 56.0;
    final gap = SizedBox(width: compact ? 6 : 0);
    return Row(
      mainAxisAlignment: compact
          ? MainAxisAlignment.center
          : MainAxisAlignment.spaceBetween,
      mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
      children: [
        RoundIconButton(
          icon: Icons.shuffle_rounded,
          label: player.shuffle ? 'Aleatório: ligado' : 'Aleatório: desligado',
          color: player.shuffle ? p.accent : p.muted,
          onPressed: player.toggleShuffle,
        ),
        gap,
        RoundIconButton(
          icon: Icons.skip_previous_rounded,
          label: 'Anterior',
          size: big,
          iconSize: compact ? 26 : 32,
          onPressed: player.previous,
        ),
        gap,
        compact
            ? const PlayPauseButton(size: 52, radius: 20, iconSize: 28)
            : const PlayPauseButton(),
        gap,
        RoundIconButton(
          icon: Icons.skip_next_rounded,
          label: 'Próxima',
          size: big,
          iconSize: compact ? 26 : 32,
          onPressed: player.next,
        ),
        gap,
        RoundIconButton(
          icon: repeatIcon,
          label: repeatLabel,
          color: player.repeat == LoopMode.off ? p.muted : p.accent,
          onPressed: player.cycleRepeat,
        ),
      ],
    );
  }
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
                  'Timer de soneca',
                  style: kStyle(20, weight: 600, display: true, color: p.text),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final m in [5, 15, 30, 45, 60])
              ListTile(
                leading: Icon(Icons.bedtime_rounded, color: p.accent),
                title: Text(
                  '$m minutos',
                  style: kStyle(15, weight: 700, color: p.text),
                ),
                onTap: () {
                  player.setSleepTimer(m);
                  Navigator.pop(ctx);
                },
              ),
            if (player.sleepAt != null)
              ListTile(
                leading: Icon(Icons.alarm_off_rounded, color: p.text),
                title: Text(
                  'Desligar timer',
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

/// Barra de player de vidro na parte de baixo da versão Windows.
class DesktopPlayerBar extends StatelessWidget {
  const DesktopPlayerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final s = player.current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: Glass(
        radius: 28,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
                            'Escolha uma música fofa!',
                            style: kStyle(14, weight: 700, color: p.muted),
                          ),
                        ),
                      ],
                    )
                  : InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => openPlayer(context),
                      child: Row(
                        children: [
                          SongCover.forSong(s, size: 52, radius: 16),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  s.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(14, weight: 800, color: p.text),
                                ),
                                Text(
                                  s.artist,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(
                                    12,
                                    weight: 600,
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
                            label: lib.isLiked(s) ? 'Descurtir' : 'Curtir',
                            color: lib.isLiked(s) ? p.accent : p.muted,
                            iconSize: 20,
                            onPressed: () => lib.toggleLike(s),
                          ),
                        ],
                      ),
                    ),
            ),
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
            Expanded(
              flex: 3,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  RoundIconButton(
                    icon: Icons.bedtime_rounded,
                    label: 'Timer de soneca',
                    color: player.sleepAt != null ? p.accent : p.muted,
                    iconSize: 20,
                    onPressed: () => showSleepTimer(context),
                  ),
                  Icon(
                    Icons.volume_up_rounded,
                    color: p.muted,
                    size: 20,
                    semanticLabel: 'Volume',
                  ),
                  SizedBox(
                    width: 120,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        inactiveTrackColor: p.glass,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                      ),
                      child: Slider(
                        value: player.volume,
                        onChanged: player.setVolume,
                      ),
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

/// Painel de vidro "Tocando agora" à direita na versão Windows.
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
      padding: const EdgeInsets.fromLTRB(0, 12, 12, 12),
      child: SizedBox(
        width: 300,
        child: Glass(
          radius: 30,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
          child: s == null
              ? Center(
                  child: Text(
                    'Nada tocando ainda.\nQue tal buscar algo no YouTube Music?',
                    textAlign: TextAlign.center,
                    style: kStyle(14, weight: 700, color: p.muted),
                  ),
                )
              : ListView(
                  children: [
                    Text(
                      'Tocando agora',
                      style: kStyle(13, weight: 800, color: p.muted),
                    ),
                    const SizedBox(height: 14),
                    LayoutBuilder(
                      builder: (_, c) => DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(40),
                          boxShadow: [
                            BoxShadow(
                              color: p.covers[s.coverColorIndex].withValues(
                                alpha: 0.55,
                              ),
                              blurRadius: 30,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: SongCover.forSong(
                          s,
                          size: c.maxWidth,
                          radius: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.title,
                      style: kStyle(
                        20,
                        weight: 600,
                        display: true,
                        color: p.text,
                      ),
                    ),
                    Text(
                      s.artist,
                      style: kStyle(14, weight: 600, color: p.muted),
                    ),
                    const SizedBox(height: 18),
                    if (upNext.isNotEmpty) ...[
                      Text(
                        'A seguir',
                        style: kStyle(13, weight: 800, color: p.muted),
                      ),
                      const SizedBox(height: 8),
                      for (final (i, n) in upNext.indexed)
                        InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => player.jumpTo(player.index + 1 + i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 5),
                            child: Row(
                              children: [
                                SongCover.forSong(n, size: 36, radius: 10),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    n.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: kStyle(
                                      13.5,
                                      weight: 700,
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
      ),
    );
  }
}
