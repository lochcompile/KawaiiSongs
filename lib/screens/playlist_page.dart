import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/player_widgets.dart';

/// Uma lista de músicas com título: playlist, curtidas etc.
class PlaylistPage extends StatelessWidget {
  const PlaylistPage({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final songs = lib.playlist(name);
    return KawaiiBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: p.ink,
          title: Text(
            name,
            style: kStyle(22, weight: 600, display: true, color: p.text),
          ),
          actions: [
            IconButton(
              tooltip: context.tr('Apagar playlist'),
              icon: Icon(Icons.delete_outline_rounded, color: p.ink),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(context.tr('Apagar "{name}"?', {'name': name})),
                    content: Text(
                      context.tr('As músicas continuam na sua biblioteca.'),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: Text(context.tr('Cancelar')),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        child: Text(context.tr('Apagar')),
                      ),
                    ],
                  ),
                );
                if (ok == true && context.mounted) {
                  lib.deletePlaylist(name);
                  Navigator.pop(context);
                }
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: songs.isEmpty
                  ? EmptyBunny(
                      title: context.tr('Playlist vazinha'),
                      message: context.tr(
                        'Use o menu "…" de uma música e escolha "Pôr numa playlist".',
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                      children: [
                        Row(
                          children: [
                            PillButton(
                              icon: Icons.play_arrow_rounded,
                              label: context.tr('Tocar'),
                              onPressed: () => player.playQueue(songs),
                            ),
                            const SizedBox(width: 10),
                            PillButton(
                              icon: Icons.shuffle_rounded,
                              label: context.tr('Misturar'),
                              filled: false,
                              onPressed: () {
                                if (!player.shuffle) player.toggleShuffle();
                                player.playQueue(songs);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        for (final (i, s) in songs.indexed)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 9),
                            child: SongTile(
                              song: s,
                              playlist: name,
                              onTap: () => player.playQueue(songs, start: i),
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
