import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/lyrics.dart';
import '../models/song.dart';
import '../screens/lyrics_page.dart';
import '../services/lyrics_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import 'glass.dart';

void openLyrics(BuildContext context) {
  Navigator.of(context).push(
    PageRouteBuilder(
      pageBuilder: (_, _, _) => const LyricsPage(),
      transitionsBuilder: (_, anim, _, child) => FadeTransition(
        opacity: anim,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
          child: child,
        ),
      ),
      transitionDuration: const Duration(milliseconds: 380),
    ),
  );
}

/// Pede a letra da música (uma vez só) depois de desenhar a tela.
void requestLyrics(BuildContext context, Song song, Duration duration) {
  final service = context.read<LyricsService>();
  if (service.stateFor(song) != LyricsState.idle) return;
  WidgetsBinding.instance.addPostFrameCallback(
    (_) => service.ensure(song, duration: duration),
  );
}

/// Texto de "♪" para as pausas da letra.
String lyricText(LyricLine l) => l.text.isEmpty ? '♪' : l.text;

/// Cartão de vidro com a linha da letra que está tocando agora,
/// a anterior e as próximas. Toque para abrir a letra inteira.
class LyricsCard extends StatelessWidget {
  const LyricsCard({super.key, this.compact = false});

  /// Versão menor, para o painel "Tocando agora" do Windows.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final service = context.watch<LyricsService>();
    final s = player.current;
    if (s == null) return const SizedBox.shrink();
    requestLyrics(context, s, player.duration);
    final state = service.stateFor(s);
    final l = service.lyricsFor(s);

    final Widget body = switch (state) {
      LyricsState.idle || LyricsState.loading => _Note(
        text: 'Procurando a letra…',
        loading: true,
        compact: compact,
      ),
      LyricsState.error => _Note(
        text: 'Não consegui buscar a letra agora.',
        action: 'Tentar de novo',
        onAction: () => service.retry(s, duration: player.duration),
        compact: compact,
      ),
      LyricsState.notFound => _Note(
        text: 'Ainda não achei a letra desta música.',
        compact: compact,
      ),
      LyricsState.found when l!.instrumental => _Note(
        text: '♪  Música instrumental  ♪',
        compact: compact,
      ),
      LyricsState.found when l!.synced => _SyncedPreview(
        lyrics: l,
        index: l.indexAt(player.position),
        compact: compact,
      ),
      LyricsState.found => _PlainPreview(lyrics: l!, compact: compact),
    };

    return Glass(
      radius: compact ? 20 : 28,
      blur: compact ? 0 : 22,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => openLyrics(context),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              compact ? 14 : 18,
              compact ? 12 : 14,
              compact ? 10 : 12,
              compact ? 12 : 16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        gradient: p.accentGradient,
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Icon(
                        Icons.lyrics_rounded,
                        size: 15,
                        color: p.onAccent,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Letra',
                      style: kStyle(
                        compact ? 15 : 17,
                        weight: 600,
                        display: true,
                        color: p.text,
                      ),
                    ),
                    if (l != null && l.synced) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: p.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          'ao vivo',
                          style: kStyle(11, weight: 800, color: p.accent),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Icon(
                      Icons.open_in_full_rounded,
                      size: 18,
                      color: p.muted,
                      semanticLabel: 'Abrir letra inteira',
                    ),
                  ],
                ),
                SizedBox(height: compact ? 8 : 10),
                body,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.text,
    required this.compact,
    this.loading = false,
    this.action,
    this.onAction,
  });
  final String text;
  final bool compact;
  final bool loading;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return SizedBox(
      height: compact ? 44 : 64,
      child: Row(
        children: [
          if (loading) ...[
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: p.accent),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(text, style: kStyle(14, weight: 700, color: p.muted)),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}

class _SyncedPreview extends StatelessWidget {
  const _SyncedPreview({
    required this.lyrics,
    required this.index,
    required this.compact,
  });
  final Lyrics lyrics;
  final int index;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lines = lyrics.lines;
    String? at(int i) =>
        i >= 0 && i < lines.length ? lyricText(lines[i]) : null;
    final current = index < 0 ? '♪' : at(index)!;
    final next = at(index + 1);
    final after = compact ? null : at(index + 2);
    return SizedBox(
      height: compact ? 78 : 112,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 380),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.25),
              end: Offset.zero,
            ).animate(anim),
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topLeft,
          children: [...previous, ?current],
        ),
        child: Column(
          key: ValueKey(index),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              current,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: kStyle(
                compact ? 17 : 21,
                weight: 600,
                display: true,
                color: p.text,
                height: 1.2,
              ),
            ),
            if (next != null) ...[
              const SizedBox(height: 6),
              Text(
                next,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kStyle(
                  compact ? 13.5 : 15,
                  weight: 700,
                  color: p.muted.withValues(alpha: 0.85),
                ),
              ),
            ],
            if (after != null) ...[
              const SizedBox(height: 4),
              Text(
                after,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kStyle(
                  14,
                  weight: 700,
                  color: p.muted.withValues(alpha: 0.5),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlainPreview extends StatelessWidget {
  const _PlainPreview({required this.lyrics, required this.compact});
  final Lyrics lyrics;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final shown = lyrics.lines
        .where((l) => l.text.isNotEmpty)
        .take(compact ? 2 : 3)
        .map((l) => l.text)
        .join('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          shown,
          maxLines: compact ? 2 : 3,
          overflow: TextOverflow.ellipsis,
          style: kStyle(15, weight: 700, color: p.text, height: 1.4),
        ),
        const SizedBox(height: 6),
        Text(
          'Letra sem tempos · toque para ver inteira',
          style: kStyle(12, weight: 700, color: p.muted),
        ),
      ],
    );
  }
}
