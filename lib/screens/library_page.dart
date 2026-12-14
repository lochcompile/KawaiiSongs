import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/music_widgets.dart';
import '../theme/kawaii_theme.dart';
import '../l10n/l10n.dart';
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
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final List<Song> songs = switch (_tab) {
      0 => lib.songs,
      1 => lib.likedSongs,
      _ => const <Song>[],
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 30, 14, 24),
      children: [
        PageBanner(
          title: context.tr('Biblioteca'),
          subtitle: context.tr('suas coisinhas'),
          critter: CritterKind.bear,
          actions: [
            InkIconButton(
              icon: Icons.library_add_rounded,
              label: context.tr('Adicionar músicas'),
              onPressed: () => importMusic(context),
            ),
            if (LibraryService.canImportFolder)
              InkIconButton(
                icon: Icons.create_new_folder_rounded,
                label: context.tr('Adicionar pasta'),
                onPressed: () => importMusic(context, folder: true),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 7,
          runSpacing: 8,
          children: [
            KawaiiChip(
              label: context.tr('Músicas ({n})', {'n': lib.songs.length}),
              selected: _tab == 0,
              onTap: () => setState(() => _tab = 0),
            ),
            KawaiiChip(
              label: context.tr('Curtidas ({n})', {'n': lib.likedSongs.length}),
              selected: _tab == 1,
              onTap: () => setState(() => _tab = 1),
            ),
            KawaiiChip(
              label: context.tr('Playlists ({n})', {
                'n': lib.playlistNames.length,
              }),
              selected: _tab == 2,
              onTap: () => setState(() => _tab = 2),
            ),
            KawaiiChip(
              label: context.tr('Artistas ({n})', {
                'n': lib.followedArtists.length,
              }),
              selected: _tab == 3,
              onTap: () => setState(() => _tab = 3),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_tab == 3) ...[
          if (lib.followedArtists.isEmpty)
            EmptyBunny(
              title: context.tr('Nenhum artista ainda'),
              message: context.tr(
                'Na página de um artista, toque em Seguir para guardar aqui.',
              ),
            )
          else
            Wrap(
              spacing: 18,
              runSpacing: 18,
              children: [
                for (final a in lib.followedArtists)
                  Semantics(
                    button: true,
                    label: a.title,
                    excludeSemantics: true,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => openMusicItem(context, a),
                      child: SizedBox(
                        width: 104,
                        child: Column(
                          children: [
                            MusicCover(item: a, size: 96),
                            const SizedBox(height: 6),
                            Text(
                              a.title,
                              maxLines: 2,
                              textAlign: TextAlign.center,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(
                                13.5,
                                weight: 800,
                                color: context.kp.text,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ] else if (_tab == 2) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: PillButton(
              icon: Icons.add_rounded,
              label: context.tr('Nova playlist'),
              filled: false,
              onPressed: () async {
                final name = await askPlaylistName(context);
                if (name != null &&
                    !lib.createPlaylist(name) &&
                    context.mounted) {
                  showCuteSnack(
                    context,
                    context.tr('Esse nome está vazio ou já existe.'),
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 16),
          if (lib.playlistNames.isEmpty)
            EmptyBunny(
              title: context.tr('Nenhuma playlist'),
              message: context.tr('Crie a primeira e encha de músicas fofas!'),
            )
          else
            Wrap(
              spacing: 16,
              runSpacing: 22,
              children: [
                for (final (i, n) in lib.playlistNames.indexed)
                  PlaylistCard(name: n, index: i, size: 140),
              ],
            ),
        ] else if (songs.isEmpty)
          EmptyBunny(
            title: _tab == 0
                ? context.tr('Nenhuma música ainda')
                : context.tr('Nenhuma curtida ainda'),
            message: _tab == 0
                ? context.tr('Toque em "Adicionar músicas" para começar.')
                : context.tr(
                    'Toque no coraçãozinho de uma música para guardar aqui.',
                  ),
            action: _tab == 0
                ? PillButton(
                    icon: Icons.library_add_rounded,
                    label: context.tr('Adicionar músicas'),
                    onPressed: () => importMusic(context),
                  )
                : null,
          )
        else ...[
          Row(
            children: [
              PillButton(
                icon: Icons.play_arrow_rounded,
                label: context.tr('Tocar tudo'),
                onPressed: () => player.playQueue(songs),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final (i, s) in songs.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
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
