import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/lyrics.dart';
import '../services/lyrics_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/player_widgets.dart';

/// Letra em tela cheia: a linha que está tocando fica grande e a tela
/// rola sozinha. Toque numa linha para pular para aquele trecho.
class LyricsPage extends StatefulWidget {
  const LyricsPage({super.key});

  @override
  State<LyricsPage> createState() => _LyricsPageState();
}

class _LyricsPageState extends State<LyricsPage> {
  final _scroll = ScrollController();
  List<GlobalKey> _keys = const [];
  Lyrics? _keysFor;
  int _shown = -2;
  DateTime _userScrolled = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _follow(int index, {required bool animate}) {
    if (index == _shown) return;
    // Se a pessoa rolou a letra com o dedo, espera um pouquinho antes de seguir.
    if (DateTime.now().difference(_userScrolled) < const Duration(seconds: 4)) {
      return;
    }
    _shown = index;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (index < 0) {
        if (_scroll.hasClients) {
          animate
              ? _scroll.animateTo(
                  0,
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                )
              : _scroll.jumpTo(0);
        }
        return;
      }
      final ctx = _keys[index].currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.38,
        duration: animate ? const Duration(milliseconds: 450) : Duration.zero,
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final service = context.watch<LyricsService>();
    final s = player.current;
    if (s != null) requestLyrics(context, s, player.duration);
    final l = s == null ? null : service.lyricsFor(s);
    final state = s == null ? LyricsState.notFound : service.stateFor(s);

    Widget content;
    if (l != null && l.synced) {
      if (!identical(_keysFor, l)) {
        _keysFor = l;
        _keys = List.generate(l.lines.length, (_) => GlobalKey());
        _shown = -2;
      }
      final index = l.indexAt(player.position);
      _follow(index, animate: _shown != -2);
      content = LayoutBuilder(
        builder: (context, c) => NotificationListener<UserScrollNotification>(
          onNotification: (_) {
            _userScrolled = DateTime.now();
            return false;
          },
          child: ShaderMask(
            // As linhas somem suavemente nas bordas de cima e de baixo.
            shaderCallback: (r) => const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: [0, 0.12, 0.85, 1],
              colors: [
                Colors.transparent,
                Colors.white,
                Colors.white,
                Colors.transparent,
              ],
            ).createShader(r),
            blendMode: BlendMode.dstIn,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.fromLTRB(
                24,
                c.maxHeight * 0.3,
                24,
                c.maxHeight * 0.55,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, line) in l.lines.indexed)
                    _Line(
                      key: _keys[i],
                      kind: CritterKind.forMotif(s!.motif),
                      text: lyricText(line),
                      active: i == index,
                      past: i < index,
                      onTap: () {
                        _userScrolled = DateTime.fromMillisecondsSinceEpoch(0);
                        player.seek(line.time);
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    } else if (l != null && !l.instrumental) {
      content = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Text(
          l.lines.map((e) => e.text).join('\n'),
          style: kStyle(19, weight: 700, color: p.text, height: 1.6),
        ),
      );
    } else {
      content = Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Critter(
                state == LyricsState.error ? CritterKind.bear : CritterKind.cat,
                size: 84,
              ),
              const SizedBox(height: 14),
              Text(
                switch (state) {
                  LyricsState.idle ||
                  LyricsState.loading => context.tr('Procurando a letra…'),
                  LyricsState.error => context.tr(
                    'Não consegui buscar a letra agora.',
                  ),
                  _ when l?.instrumental == true => context.tr(
                    '♪  Música instrumental  ♪',
                  ),
                  _ => context.tr('Ainda não achei a letra desta música.'),
                },
                textAlign: TextAlign.center,
                style: kStyle(20, weight: 600, display: true, color: p.text),
              ),
              const SizedBox(height: 6),
              if (state == LyricsState.error && s != null)
                PillButton(
                  icon: Icons.refresh_rounded,
                  label: context.tr('Tentar de novo'),
                  onPressed: () => service.retry(s, duration: player.duration),
                )
              else if (state == LyricsState.notFound && !(s?.isOnline ?? true))
                Text(
                  context.tr(
                    'Dica: ponha um arquivo .lrc com o mesmo nome ao lado da música.',
                  ),
                  textAlign: TextAlign.center,
                  style: kStyle(14, weight: 600, color: p.muted),
                ),
            ],
          ),
        ),
      );
    }

    return KawaiiBackdrop(
      tint: s == null ? null : p.cover(s.coverColorIndex),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        InkIconButton(
                          icon: Icons.keyboard_arrow_down_rounded,
                          label: context.tr('Fechar letra'),
                          onPressed: () => Navigator.pop(context),
                        ),
                        if (s != null) ...[
                          const SizedBox(width: 10),
                          SongCover.forSong(s, size: 44, radius: 11),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(
                                    17,
                                    weight: 600,
                                    display: true,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  s.artistIn(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(
                                    13,
                                    weight: 800,
                                    color: p.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else
                          const Spacer(),
                      ],
                    ),
                  ),
                  Expanded(child: content),
                  if (s != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Panel(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                        child: Column(
                          children: [
                            const TransportControls(compact: true),
                            const SeekBar(compact: true),
                            if (l != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                context.tr('Letra: {source}', {
                                  'source': l.source,
                                }),
                                style: kStyle(
                                  11.5,
                                  weight: 700,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Uma linha da letra. A que está tocando vira um balão de conversa,
/// falado pelo bichinho da música.
class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.kind,
    required this.text,
    required this.active,
    required this.past,
    required this.onTap,
  });
  final CritterKind kind;
  final String text;
  final bool active;
  final bool past;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final style = kStyle(
      active ? 25 : 23,
      weight: 600,
      display: true,
      height: 1.25,
      color: active ? p.text : p.muted.withValues(alpha: past ? 0.45 : 0.75),
    );
    return Semantics(
      button: true,
      label: text,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerLeft,
            child: active
                ? TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0.75, end: 1),
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutBack,
                    builder: (context, v, child) => Transform.scale(
                      scale: v,
                      alignment: Alignment.bottomLeft,
                      child: child,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Critter(kind, size: 40, bounce: true),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.fromLTRB(14, 8, 14, 9),
                            decoration: BoxDecoration(
                              color: p.soft,
                              borderRadius: LyricBubble.shape,
                              border: Border.all(color: p.ink, width: 2.5),
                              boxShadow: inkShadow(p, x: 2, y: 3),
                            ),
                            child: Text(text, style: style),
                          ),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.fromLTRB(50, 4, 0, 4),
                    child: Text(text, style: style),
                  ),
          ),
        ),
      ),
    );
  }
}
