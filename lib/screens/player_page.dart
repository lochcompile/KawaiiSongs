import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/glass.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/player_widgets.dart';

/// Player em tela cheia, com orelhinhas de coelho espiando a capa.
class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final s = player.current;
    // O fundo do player usa as cores da capa que está tocando.
    final blobs = s == null
        ? null
        : [
            p.covers[s.coverColorIndex],
            p.covers[(s.coverColorIndex + 1) % 4],
            p.accent2.withValues(alpha: 0.7),
          ];
    return KawaiiBackdrop(
      colors: blobs,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: s == null
              ? EmptyBunny(
                  title: 'Nada tocando',
                  message: 'Escolha uma música na biblioteca.',
                  action: PillButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    label: 'Voltar',
                    onPressed: () => Navigator.pop(context),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, c) {
                    final coverSize = math.min(
                      320.0,
                      math.min(c.maxWidth - 56, c.maxHeight * 0.38),
                    );
                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                              child: Row(
                                children: [
                                  RoundIconButton(
                                    icon: Icons.keyboard_arrow_down_rounded,
                                    label: 'Minimizar player',
                                    iconSize: 30,
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          'TOCANDO AGORA',
                                          style: kStyle(
                                            11,
                                            weight: 800,
                                            color: p.muted,
                                            letterSpacing: 1,
                                          ),
                                        ),
                                        Text(
                                          '${player.index + 1} de ${player.queue.length}',
                                          style: kStyle(
                                            14,
                                            weight: 800,
                                            color: p.text,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SongMenuButton(song: s),
                                ],
                              ),
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  28,
                                  0,
                                  28,
                                  8,
                                ),
                                child: Column(
                                  children: [
                                    SizedBox(height: coverSize * 0.18),
                                    Stack(
                                      clipBehavior: Clip.none,
                                      alignment: Alignment.topCenter,
                                      children: [
                                        Positioned(
                                          top: -coverSize * 0.165,
                                          child: BunnyEars(
                                            width: coverSize / 2,
                                          ),
                                        ),
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              coverSize * 0.19,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: p.accent.withValues(
                                                  alpha: 0.55,
                                                ),
                                                blurRadius: 50,
                                                spreadRadius: -16,
                                                offset: const Offset(0, 26),
                                              ),
                                            ],
                                          ),
                                          child: SongCover.forSong(
                                            s,
                                            size: coverSize,
                                            radius: coverSize * 0.19,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                s.title,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                                style: kStyle(
                                                  23,
                                                  weight: 600,
                                                  display: true,
                                                  color: p.text,
                                                ),
                                              ),
                                              Text(
                                                s.artist,
                                                style: kStyle(
                                                  15,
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
                                          label: lib.isLiked(s)
                                              ? 'Descurtir'
                                              : 'Curtir',
                                          color: lib.isLiked(s)
                                              ? p.accent
                                              : p.muted,
                                          size: 48,
                                          iconSize: 28,
                                          onPressed: () => lib.toggleLike(s),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Glass(
                                      radius: 28,
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        6,
                                        14,
                                        12,
                                      ),
                                      child: const Column(
                                        children: [
                                          SeekBar(),
                                          SizedBox(height: 6),
                                          TransportControls(),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const LyricsCard(),
                                    if (player.lastError != null) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        player.lastError!,
                                        textAlign: TextAlign.center,
                                        style: kStyle(
                                          14,
                                          weight: 700,
                                          color: p.accent,
                                        ),
                                      ),
                                    ],
                                    if (player.sleepAt != null) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.soft,
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.bedtime_rounded,
                                              size: 18,
                                              color: p.accent,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Soneca às ${TimeOfDay.fromDateTime(player.sleepAt!).format(context)}',
                                              style: kStyle(
                                                13.5,
                                                weight: 800,
                                                color: p.text,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  RoundIconButton(
                                    icon: Icons.queue_music_rounded,
                                    label: 'Fila',
                                    color: p.muted,
                                    onPressed: () => _showQueue(context),
                                  ),
                                  RoundIconButton(
                                    icon: Icons.lyrics_rounded,
                                    label: 'Letra',
                                    color: p.muted,
                                    onPressed: () => openLyrics(context),
                                  ),
                                  RoundIconButton(
                                    icon: Icons.bedtime_rounded,
                                    label: 'Timer de soneca',
                                    color: player.sleepAt != null
                                        ? p.accent
                                        : p.muted,
                                    onPressed: () => showSleepTimer(context),
                                  ),
                                  RoundIconButton(
                                    icon: Icons.playlist_add_rounded,
                                    label: 'Pôr numa playlist',
                                    color: p.muted,
                                    onPressed: () =>
                                        showAddToPlaylist(context, s),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  void _showQueue(BuildContext context) {
    final p = context.kp;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (ctx, scroll) => Consumer<PlayerService>(
          builder: (ctx, player, _) => ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
            children: [
              Text(
                'Fila',
                style: kStyle(22, weight: 600, display: true, color: p.text),
              ),
              const SizedBox(height: 8),
              for (final (i, s) in player.queue.indexed)
                ListTile(
                  leading: SongCover.forSong(s, size: 40, radius: 12),
                  title: Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kStyle(
                      14.5,
                      weight: i == player.index ? 900 : 700,
                      color: i == player.index ? p.accent : p.text,
                    ),
                  ),
                  subtitle: Text(
                    s.artist,
                    style: kStyle(12.5, weight: 600, color: p.muted),
                  ),
                  onTap: () => player.jumpTo(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
