import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/library_service.dart';
import '../services/equalizer_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/equalizer_panel.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/player_widgets.dart';

/// Player em tela cheia: a capa vira uma polaroide com fita adesiva (e um
/// gatinho espiando), e os controles e a letra ficam em janelinhas.
class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final s = player.current;
    // O fundo do player puxa para a cor da capinha que está tocando.
    return KawaiiBackdrop(
      tint: s == null ? null : p.cover(s.coverColorIndex),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: s == null
              ? EmptyBunny(
                  title: context.tr('Nada tocando'),
                  message: context.tr('Escolha uma música na biblioteca.'),
                  action: PillButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    label: context.tr('Voltar'),
                    onPressed: () => Navigator.pop(context),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, c) {
                    final photo = math.min(
                      280.0,
                      math.min(c.maxWidth - 140, c.maxHeight * 0.3),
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
                                  InkIconButton(
                                    icon: Icons.keyboard_arrow_down_rounded,
                                    label: context.tr('Minimizar player'),
                                    onPressed: () => Navigator.pop(context),
                                  ),
                                  Expanded(
                                    child: Column(
                                      children: [
                                        Text(
                                          context.tr('TOCANDO AGORA'),
                                          style: kStyle(
                                            11,
                                            weight: 900,
                                            color: p.muted,
                                            letterSpacing: 0.6,
                                          ),
                                        ),
                                        Text(
                                          context.tr('{i} de {n}', {
                                            'i': player.index + 1,
                                            'n': player.queue.length,
                                          }),
                                          style: kStyle(
                                            15,
                                            weight: 600,
                                            display: true,
                                            color: p.ink,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: p.paper,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: p.ink,
                                        width: 2,
                                      ),
                                      boxShadow: inkShadow(p, x: 2, y: 3),
                                    ),
                                    child: SongMenuButton(song: s),
                                  ),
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
                                    const SizedBox(height: 26),
                                    Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Polaroid(
                                          width: photo + 22,
                                          photoHeight: photo * 0.9,
                                          angle: -0.035,
                                          twoTapes: true,
                                          big: true,
                                          caption: s.title,
                                          photo: SongPhoto(
                                            song: s,
                                            critterSize: photo * 0.55,
                                            bounce: player.isPlaying,
                                          ),
                                        ),
                                        const Positioned(
                                          right: -34,
                                          bottom: -10,
                                          child: Critter(
                                            CritterKind.cat,
                                            size: 46,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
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
                                                  21,
                                                  weight: 600,
                                                  display: true,
                                                  color: p.text,
                                                ),
                                              ),
                                              Text(
                                                s.artistIn(context),
                                                style: kStyle(
                                                  14.5,
                                                  weight: 800,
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
                                          color: lib.isLiked(s)
                                              ? p.accent
                                              : p.muted,
                                          size: 48,
                                          iconSize: 28,
                                          onPressed: () => lib.toggleLike(s),
                                        ),
                                      ],
                                    ),
                                    if (player.playingVia != null) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.cast_connected_rounded,
                                            size: 16,
                                            color: p.muted,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            context.tr('tocando pelo {app}', {
                                              'app': player.playingVia,
                                            }),
                                            style: kStyle(
                                              13,
                                              weight: 800,
                                              color: p.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                    if (player.canSwitchVersion) ...[
                                      const SizedBox(height: 10),
                                      const VersionSwitch(),
                                    ],
                                    const SizedBox(height: 10),
                                    WindowPanel(
                                      title: context.tr('tocando'),
                                      icon: Doodle.note,
                                      child: Padding(
                                        padding: EdgeInsets.fromLTRB(
                                          12,
                                          10,
                                          12,
                                          10,
                                        ),
                                        child: Column(
                                          children: [
                                            SeekBar(),
                                            TransportControls(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    const LyricsCard(),
                                    if (player.lastError != null) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        player.lastError!.of(context),
                                        textAlign: TextAlign.center,
                                        style: kStyle(
                                          14,
                                          weight: 800,
                                          color: p.ink,
                                        ),
                                      ),
                                      if (player.errorDetail != null)
                                        SelectableText(
                                          context.tr('Detalhe: {d}', {
                                            'd': player.errorDetail,
                                          }),
                                          textAlign: TextAlign.center,
                                          style: kStyle(
                                            11,
                                            weight: 600,
                                            color: p.muted,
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
                                            99,
                                          ),
                                          border: Border.all(
                                            color: p.ink,
                                            width: 2,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.bedtime_rounded,
                                              size: 18,
                                              color: p.ink,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              context.tr('Soneca às {time}', {
                                                'time': TimeOfDay.fromDateTime(
                                                  player.sleepAt!,
                                                ).format(context),
                                              }),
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
                                  InkIconButton(
                                    icon: Icons.queue_music_rounded,
                                    label: context.tr('Fila'),
                                    onPressed: () => _showQueue(context),
                                  ),
                                  InkIconButton(
                                    icon: Icons.lyrics_rounded,
                                    label: context.tr('Letra'),
                                    onPressed: () => openLyrics(context),
                                  ),
                                  InkIconButton(
                                    icon: Icons.equalizer_rounded,
                                    label: context.tr('Equalizador'),
                                    fill:
                                        context
                                            .watch<EqualizerService>()
                                            .enabled
                                        ? p.soft
                                        : null,
                                    onPressed: () =>
                                        showEqualizerSheet(context),
                                  ),
                                  InkIconButton(
                                    icon: Icons.bedtime_rounded,
                                    label: context.tr('Timer de soneca'),
                                    fill: player.sleepAt != null
                                        ? p.soft
                                        : null,
                                    onPressed: () => showSleepTimer(context),
                                  ),
                                  InkIconButton(
                                    icon: Icons.playlist_add_rounded,
                                    label: context.tr('Pôr numa playlist'),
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
                context.tr('Fila'),
                style: kStyle(22, weight: 600, display: true, color: p.text),
              ),
              const SizedBox(height: 8),
              for (final (i, s) in player.queue.indexed)
                ListTile(
                  leading: SongCover.forSong(s, size: 40, radius: 10),
                  title: Text(
                    s.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kStyle(
                      14.5,
                      weight: i == player.index ? 900 : 700,
                      color: i == player.index ? p.ink : p.text,
                    ),
                  ),
                  subtitle: Text(
                    s.artistIn(context),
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

/// "Áudio | Clipe": por padrão toca o áudio oficial (o de estúdio);
/// aqui dá para trocar para o som do clipe e voltar.
class VersionSwitch extends StatelessWidget {
  const VersionSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<PlayerService>();
    final video = player.onVideo;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      children: [
        KawaiiChip(
          label: context.tr('Áudio'),
          icon: Icons.graphic_eq_rounded,
          selected: !video,
          onTap: video ? player.switchVersion : () {},
        ),
        KawaiiChip(
          label: context.tr('Clipe'),
          icon: Icons.smart_display_rounded,
          selected: video,
          onTap: video ? () {} : player.switchVersion,
        ),
      ],
    );
  }
}
