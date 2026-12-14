import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import '../services/library_service.dart';
import '../services/app_log.dart';
import '../services/online_music.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/music_widgets.dart';
import '../widgets/player_widgets.dart';

/// Um álbum, artista ou playlist do Spotify.
class MusicPageScreen extends StatefulWidget {
  const MusicPageScreen({super.key, required this.item});
  final MusicItem item;

  @override
  State<MusicPageScreen> createState() => _MusicPageScreenState();
}

class _MusicPageScreenState extends State<MusicPageScreen> {
  MusicPage? _page;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final online = context.read<OnlineMusic?>();
    final item = widget.item;
    if (online == null) {
      setState(() => _failed = true);
      return;
    }
    setState(() => _failed = false);
    try {
      // Aberto pelo nome do artista (no player): acha a página dele.
      final id =
          item.browseId ??
          (item.kind == MusicKind.artist
              ? await online.findArtist(item.title)
              : null);
      if (id == null) throw StateError('não achei "${item.title}"');
      final page = await online.browse(id);
      if (mounted) setState(() => _page = page);
    } catch (e) {
      appLog.add('Spotify', 'não abriu ${item.browseId ?? item.title}: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  void _play(List<Song> songs, int i) =>
      context.read<PlayerService>().playQueue(songs, start: i);

  void _save(MusicPage page) {
    final lib = context.read<LibraryService>();
    final name = page.title.isEmpty ? widget.item.title : page.title;
    lib.addAllToPlaylist(name, page.songs);
    showCuteSnack(context, context.tr('Guardada em "{name}"!', {'name': name}));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final page = _page;
    final item = widget.item;
    final artist = item.kind == MusicKind.artist;
    return KawaiiBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: p.ink,
          title: Text(
            page?.title.isNotEmpty == true ? page!.title : item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kStyle(21, weight: 600, display: true, color: p.text),
          ),
        ),
        body: Column(
          children: [
            Expanded(
              child: page == null
                  ? Center(
                      child: _failed
                          ? EmptyBunny(
                              title: context.tr('Ops!'),
                              message: context.tr(
                                'Não consegui abrir agora. Confira a internet e tente de novo.',
                              ),
                              action: PillButton(
                                icon: Icons.refresh_rounded,
                                label: context.tr('Tentar de novo'),
                                onPressed: _load,
                              ),
                            )
                          : Critter(CritterKind.cat, size: 70, bounce: true),
                    )
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        4,
                        16,
                        bottomGap(context, 20),
                      ),
                      children: [
                        _Header(item: item, page: page),
                        const SizedBox(height: 14),
                        if (page.songs.isNotEmpty) ...[
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              PillButton(
                                icon: Icons.play_arrow_rounded,
                                label: context.tr('Tocar'),
                                onPressed: () => _play(page.songs, 0),
                              ),
                              PillButton(
                                icon: Icons.shuffle_rounded,
                                label: context.tr('Misturar'),
                                filled: false,
                                onPressed: () {
                                  final player = context.read<PlayerService>();
                                  if (!player.shuffle) player.toggleShuffle();
                                  player.playQueue(page.songs);
                                },
                              ),
                              if (!artist)
                                PillButton(
                                  icon: Icons.bookmark_add_outlined,
                                  label: context.tr('Salvar como playlist'),
                                  filled: false,
                                  onPressed: () => _save(page),
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          if (artist) ...[
                            SectionTitle(context.tr('Músicas')),
                            const SizedBox(height: 8),
                          ],
                          for (final (i, s) in page.songs.indexed)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: SongTile(
                                song: s,
                                onTap: () => _play(page.songs, i),
                              ),
                            ),
                        ],
                        for (final sec in page.sections) ...[
                          const SizedBox(height: 12),
                          if (sec.title.isNotEmpty) SectionTitle(sec.title),
                          MusicCardRow(items: sec.items, onPlay: _play),
                        ],
                        if (page.songs.isEmpty && page.sections.isEmpty)
                          EmptyBunny(
                            title: context.tr('Nada por aqui'),
                            message: context.tr(
                              'O Spotify não mostrou músicas nesta página.',
                            ),
                          ),
                      ],
                    ),
            ),
            const MiniPlayer(),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.item, required this.page});
  final MusicItem item;
  final MusicPage page;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final shown = MusicItem(
      kind: item.kind,
      title: page.title.isEmpty ? item.title : page.title,
      thumbnail: page.thumbnail ?? item.thumbnail,
    );
    return Row(
      children: [
        MusicCover(item: shown, size: 120, radius: 18),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                shown.title,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: kStyle(22, weight: 600, display: true, color: p.text),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(musicKindIcon(item.kind), size: 16, color: p.ink),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      page.subtitle.isNotEmpty ? page.subtitle : item.subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(13.5, weight: 700, color: p.muted),
                    ),
                  ),
                ],
              ),
              if (page.songs.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  context.songs(page.songs.length),
                  style: kStyle(12.5, weight: 800, color: p.ink),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
