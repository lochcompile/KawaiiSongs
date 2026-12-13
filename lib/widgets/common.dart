import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';

/// Botão redondo só com ícone (sempre com dica/rótulo para acessibilidade).
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 44,
    this.iconSize = 22,
    this.background,
    this.color,
    this.radius,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double iconSize;
  final Color? background;
  final Color? color;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Tooltip(
      message: label,
      child: Material(
        color: background ?? Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius ?? size)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: iconSize, color: color ?? p.text, semanticLabel: label),
          ),
        ),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(text, style: kStyle(19, weight: 600, display: true, color: context.kp.text)),
        ),
        ?trailing,
      ],
    );
  }
}

class KawaiiChip extends StatelessWidget {
  const KawaiiChip({super.key, required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? p.accent : p.surface,
        shape: StadiumBorder(side: selected ? BorderSide.none : BorderSide(color: p.line, width: 1.5)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            child: Text(label, style: kStyle(13.5, weight: 700, color: selected ? p.onAccent : p.text)),
          ),
        ),
      ),
    );
  }
}

class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.icon, required this.label, required this.onPressed, this.filled = true});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Material(
      color: filled ? p.accent : p.surface,
      shape: StadiumBorder(side: filled ? BorderSide.none : BorderSide(color: p.line, width: 1.5)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: filled ? p.onAccent : p.text),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: kStyle(14.5, weight: 800, color: filled ? p.onAccent : p.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uma linha de música: capinha, título, artista, coração e menu.
class SongTile extends StatelessWidget {
  const SongTile({super.key, required this.song, required this.onTap, this.playlist, this.coverSize = 52});

  final Song song;
  final VoidCallback onTap;

  /// Se a linha está dentro de uma playlist (mostra "tirar da playlist").
  final String? playlist;
  final double coverSize;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.watch<PlayerService>();
    final isCurrent = player.current == song;
    final liked = lib.isLiked(song);
    return Material(
      color: isCurrent ? p.soft : p.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(
            children: [
              SongCover.forSong(song, size: coverSize),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(15, weight: 800, color: p.text),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(13, weight: 600, color: p.muted),
                    ),
                  ],
                ),
              ),
              RoundIconButton(
                icon: liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                label: liked ? 'Descurtir' : 'Curtir',
                color: liked ? p.accent : p.muted,
                onPressed: () => lib.toggleLike(song),
              ),
              SongMenuButton(song: song, playlist: playlist),
            ],
          ),
        ),
      ),
    );
  }
}

class SongMenuButton extends StatelessWidget {
  const SongMenuButton({super.key, required this.song, this.playlist});
  final Song song;
  final String? playlist;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return PopupMenuButton<String>(
      tooltip: 'Mais opções',
      icon: Icon(Icons.more_horiz_rounded, color: p.muted),
      onSelected: (v) async {
        final lib = context.read<LibraryService>();
        final player = context.read<PlayerService>();
        switch (v) {
          case 'queue':
            player.addToQueue(song);
            showCuteSnack(context, 'Adicionada à fila!');
          case 'playlist':
            await showAddToPlaylist(context, song);
          case 'unlist':
            lib.removeFromPlaylist(playlist!, song);
          case 'remove':
            player.removeFromLibrary(song);
            lib.removeSong(song);
            if (context.mounted) showCuteSnack(context, 'Tirada da biblioteca (o arquivo continua no lugar).');
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'queue', child: Text('Tocar depois')),
        const PopupMenuItem(value: 'playlist', child: Text('Pôr numa playlist')),
        if (playlist != null) const PopupMenuItem(value: 'unlist', child: Text('Tirar desta playlist')),
        const PopupMenuItem(value: 'remove', child: Text('Tirar da biblioteca')),
      ],
    );
  }
}

void showCuteSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

Future<String?> askPlaylistName(BuildContext context) {
  final controller = TextEditingController();
  final p = context.kp;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Nova playlist', style: kStyle(22, weight: 600, display: true, color: p.text)),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Ex.: Sonecas fofas'),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('Criar')),
      ],
    ),
  );
}

Future<void> showAddToPlaylist(BuildContext context, Song song) async {
  final lib = context.read<LibraryService>();
  final p = context.kp;
  final chosen = await showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Pôr em qual playlist?', style: kStyle(20, weight: 600, display: true, color: p.text)),
            const SizedBox(height: 8),
            for (final name in lib.playlistNames)
              ListTile(
                leading: Icon(Icons.queue_music_rounded, color: p.accent),
                title: Text(name, style: kStyle(15, weight: 700, color: p.text)),
                onTap: () => Navigator.pop(ctx, name),
              ),
            ListTile(
              leading: Icon(Icons.add_rounded, color: p.text),
              title: Text('Criar nova playlist', style: kStyle(15, weight: 700, color: p.text)),
              onTap: () => Navigator.pop(ctx, '\u0000new'),
            ),
          ],
        ),
      ),
    ),
  );
  if (chosen == null || !context.mounted) return;
  var name = chosen;
  if (chosen == '\u0000new') {
    final n = await askPlaylistName(context);
    if (n == null || n.trim().isEmpty) return;
    name = n.trim();
    lib.createPlaylist(name);
  }
  lib.addToPlaylist(name, song);
  if (context.mounted) showCuteSnack(context, 'Guardada em "$name"!');
}

/// Estado vazio fofo, com a coelhinha.
class EmptyBunny extends StatelessWidget {
  const EmptyBunny({super.key, required this.title, required this.message, this.action});
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Bunny(size: 96),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: kStyle(22, weight: 600, display: true, color: p.text),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: kStyle(15, weight: 600, color: p.muted),
            ),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

/// Importa músicas e avisa quantas entraram.
Future<void> importMusic(BuildContext context, {bool folder = false}) async {
  final lib = context.read<LibraryService>();
  try {
    final n = folder ? await lib.importFolder() : await lib.importFiles();
    if (!context.mounted) return;
    if (n > 0) {
      showCuteSnack(context, n == 1 ? 'Uma música nova chegou!' : '$n músicas novas chegaram!');
    }
  } catch (e) {
    if (context.mounted) showCuteSnack(context, 'Ops! Não consegui importar: $e');
  }
}
