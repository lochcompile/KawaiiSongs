import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/lyrics.dart';
import '../models/song.dart';
import '../screens/lyrics_page.dart';
import '../services/lyrics_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'doodle.dart';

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

/// Janelinha "letrinha": a linha que está tocando aparece num balão de
/// conversa falado pelo bichinho da música, e a próxima vem logo abaixo.
/// Toque para abrir a letra inteira.
class LyricsCard extends StatelessWidget {
  const LyricsCard({super.key, this.compact = false});

  /// Versão sem janelinha, para o painel "Tocando agora" do Windows.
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
    final kind = CritterKind.forMotif(s.motif);

    final Widget body = switch (state) {
      LyricsState.idle || LyricsState.loading => _Note(
        text: context.tr('Procurando a letra…'),
        loading: true,
        compact: compact,
      ),
      LyricsState.error => _Note(
        text: context.tr('Não consegui buscar a letra agora.'),
        action: context.tr('Tentar de novo'),
        onAction: () => service.retry(s, duration: player.duration),
        compact: compact,
      ),
      LyricsState.notFound => _Note(
        text: context.tr('Ainda não achei a letra desta música.'),
        compact: compact,
      ),
      LyricsState.found when l!.instrumental => _Note(
        text: context.tr('♪  Música instrumental  ♪'),
        compact: compact,
      ),
      LyricsState.found when l!.synced => _SyncedPreview(
        lyrics: l,
        index: l.indexAt(player.position),
        kind: kind,
        compact: compact,
      ),
      LyricsState.found => _PlainPreview(lyrics: l!, compact: compact),
    };

    final live = l != null && l.synced;
    final open = Icon(
      Icons.open_in_full_rounded,
      size: compact ? 16 : 15,
      color: p.ink,
      semanticLabel: context.tr('Abrir letra inteira'),
    );

    if (compact) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => openLyrics(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DoodleIcon(Doodle.pencil, size: 15, color: p.ink),
                  const SizedBox(width: 5),
                  Text(
                    live
                        ? context.tr('letrinha · ao vivo')
                        : context.tr('letrinha'),
                    style: kStyle(14, weight: 600, display: true, color: p.ink),
                  ),
                  const Spacer(),
                  open,
                ],
              ),
              const SizedBox(height: 6),
              body,
            ],
          ),
        ),
      );
    }

    return Panel(
      radius: 16,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => openLyrics(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WindowBar(
                title: live
                    ? context.tr('letrinha · ao vivo')
                    : context.tr('letrinha'),
                icon: Doodle.pencil,
                buttons: const [WinGlyph.heart, WinGlyph.close],
                trailing: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: open,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
                child: body,
              ),
            ],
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
      height: compact ? 56 : 98,
      child: Row(
        children: [
          Critter(
            loading ? CritterKind.cat : CritterKind.bear,
            size: compact ? 34 : 44,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: kStyle(14, weight: 800, color: p.muted)),
          ),
          if (loading)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: p.ink,
                ),
              ),
            ),
          if (action != null)
            InkButton(
              label: action!,
              onPressed: onAction,
              fill: p.soft,
              borderWidth: 2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                action!,
                style: kStyle(13, weight: 900, color: p.text),
              ),
            ),
        ],
      ),
    );
  }
}

/// Balão de conversa com traço. [dashed] é o balão da próxima linha.
class LyricBubble extends StatelessWidget {
  const LyricBubble({
    super.key,
    required this.text,
    this.now = false,
    this.compact = false,
    this.maxLines = 2,
  });
  final String text;
  final bool now;
  final bool compact;
  final int maxLines;

  static const shape = BorderRadius.only(
    topLeft: Radius.circular(14),
    topRight: Radius.circular(14),
    bottomRight: Radius.circular(14),
    bottomLeft: Radius.circular(4),
  );

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final style = now
        ? kStyle(
            compact ? 14.5 : 16.5,
            weight: 600,
            display: true,
            color: p.text,
            height: 1.25,
          )
        : kStyle(compact ? 12.5 : 13, weight: 800, color: p.text, height: 1.3);
    final label = Text(
      text,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: style,
    );
    const pad = EdgeInsets.symmetric(horizontal: 11, vertical: 6);
    if (!now) {
      return CustomPaint(
        foregroundPainter: DashedRRectPainter(color: p.ink, radius: shape),
        child: Padding(padding: pad, child: label),
      );
    }
    return Container(
      padding: pad,
      decoration: BoxDecoration(
        color: p.soft,
        borderRadius: shape,
        border: Border.all(color: p.ink, width: 2),
      ),
      child: label,
    );
  }
}

class _SyncedPreview extends StatelessWidget {
  const _SyncedPreview({
    required this.lyrics,
    required this.index,
    required this.kind,
    required this.compact,
  });
  final Lyrics lyrics;
  final int index;
  final CritterKind kind;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final lines = lyrics.lines;
    String? at(int i) =>
        i >= 0 && i < lines.length ? lyricText(lines[i]) : null;
    final current = index < 0 ? '♪' : at(index)!;
    final next = at(index + 1);
    final avatar = compact ? 26.0 : 30.0;
    return SizedBox(
      height: compact ? 96 : 98,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 450),
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
          child: ScaleTransition(
            scale: CurvedAnimation(
              parent: anim,
              curve: Curves.easeOutBack,
            ).drive(Tween(begin: 0.7, end: 1.0)),
            alignment: Alignment.bottomLeft,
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
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Critter(kind, size: avatar),
                const SizedBox(width: 6),
                Flexible(
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 1,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: LyricBubble(
                        text: current,
                        now: true,
                        compact: compact,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (next != null) ...[
              const SizedBox(height: 7),
              Padding(
                padding: EdgeInsets.only(left: avatar + 6),
                child: Opacity(
                  opacity: 0.55,
                  child: LyricBubble(text: next, compact: compact, maxLines: 1),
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
        LyricBubble(text: shown, compact: compact, maxLines: compact ? 2 : 3),
        const SizedBox(height: 6),
        Text(
          context.tr('Letra sem tempos · toque para ver inteira'),
          style: kStyle(12, weight: 800, color: p.muted),
        ),
      ],
    );
  }
}
