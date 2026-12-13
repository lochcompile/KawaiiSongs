import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/common.dart';
import 'home_page.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final List<Song> songs = switch (_tab) {
      0 => lib.songs,
      1 => lib.likedSongs,
      _ => const <Song>[],
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Biblioteca',
                style: kStyle(28, weight: 600, display: true, color: p.text),
              ),
            ),
            RoundIconButton(
              icon: Icons.library_add_rounded,
              label: 'Adicionar músicas',
              onPressed: () => importMusic(context),
            ),
            if (LibraryService.canImportFolder)
              RoundIconButton(
                icon: Icons.create_new_folder_rounded,
                label: 'Adicionar pasta',
                onPressed: () => importMusic(context, folder: true),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KawaiiChip(
              label: 'Músicas (${lib.songs.length})',
              selected: _tab == 0,
              onTap: () => setState(() => _tab = 0),
            ),
            KawaiiChip(
              label: 'Curtidas (${lib.likedSongs.length})',
              selected: _tab == 1,
              onTap: () => setState(() => _tab = 1),
            ),
            KawaiiChip(
              label: 'Playlists (${lib.playlistNames.length})',
              selected: _tab == 2,
              onTap: () => setState(() => _tab = 2),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_tab == 2) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: PillButton(
              icon: Icons.add_rounded,
              label: 'Nova playlist',
              filled: false,
              onPressed: () async {
                final name = await askPlaylistName(context);
                if (name != null &&
                    !lib.createPlaylist(name) &&
                    context.mounted) {
                  showCuteSnack(context, 'Esse nome está vazio ou já existe.');
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          if (lib.playlistNames.isEmpty)
            const EmptyBunny(
              title: 'Nenhuma playlist',
              message: 'Crie a primeira e encha de músicas fofas!',
            )
          else
            Wrap(
              spacing: 14,
              runSpacing: 14,
              children: [
                for (final (i, n) in lib.playlistNames.indexed)
                  PlaylistCard(name: n, index: i, size: 140),
              ],
            ),
        ] else if (songs.isEmpty)
          EmptyBunny(
            title: _tab == 0 ? 'Nenhuma música ainda' : 'Nenhuma curtida ainda',
            message: _tab == 0
                ? 'Toque em "Adicionar músicas" para começar.'
                : 'Toque no coraçãozinho de uma música para guardar aqui.',
            action: _tab == 0
                ? PillButton(
                    icon: Icons.library_add_rounded,
                    label: 'Adicionar músicas',
                    onPressed: () => importMusic(context),
                  )
                : null,
          )
        else ...[
          Row(
            children: [
              PillButton(
                icon: Icons.play_arrow_rounded,
                label: 'Tocar tudo',
                onPressed: () => player.playQueue(songs),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (i, s) in songs.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SongTile(
                song: s,
                onTap: () => player.playQueue(songs, start: i),
              ),
            ),
        ],
      ],
    );
  }
}
