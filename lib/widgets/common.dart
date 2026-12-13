import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../services/settings_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'glass.dart';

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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius ?? size),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              icon,
              size: iconSize,
              color: color ?? p.text,
              semanticLabel: label,
            ),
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
          child: Text(
            text,
            style: kStyle(
              18.5,
              weight: 600,
              display: true,
              color: context.kp.text,
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Link pequeno na cor de destaque, ao lado do título de uma seção.
class SectionLink extends StatelessWidget {
  const SectionLink(this.text, {super.key, this.onTap});
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: kStyle(13, weight: 800, color: context.kp.accent),
    );
    if (onTap == null) return label;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: label,
      ),
    );
  }
}

class KawaiiChip extends StatelessWidget {
  const KawaiiChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final fg = selected ? p.onAccent : p.text;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: fg),
            const SizedBox(width: 6),
          ],
          Text(label, style: kStyle(13.5, weight: 800, color: fg)),
        ],
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      child: selected
          ? GradientButton(label: label, onPressed: onTap, child: content)
          : Glass(
              radius: 999,
              blur: 0,
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onTap,
                  child: content,
                ),
              ),
            ),
    );
  }
}

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = true,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: filled ? p.onAccent : p.text),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: kStyle(
              14.5,
              weight: 800,
              color: filled ? p.onAccent : p.text,
            ),
          ),
        ),
      ],
    );
    const pad = EdgeInsets.symmetric(horizontal: 18, vertical: 12);
    if (filled) {
      return GradientButton(
        onPressed: onPressed,
        label: label,
        padding: pad,
        child: content,
      );
    }
    return Glass(
      radius: 999,
      blur: 0,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Padding(padding: pad, child: content),
        ),
      ),
    );
  }
}

/// Uma linha de música de vidro: capinha, título, artista, duração e menu.
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.playlist,
    this.coverSize = 48,
  });

  final Song song;
  final VoidCallback onTap;

  /// Se a linha está dentro de uma playlist (mostra "tirar da playlist").
  final String? playlist;
  final double coverSize;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final player = context.watch<PlayerService>();
    final lib = context.watch<LibraryService>();
    final isCurrent = player.current == song;
    final liked = lib.isLiked(song);
    return Glass(
      radius: 20,
      blur: 0,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 2, 8),
            child: Row(
              children: [
                SongCover.forSong(song, size: coverSize, radius: 14),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kStyle(
                          14.5,
                          weight: 800,
                          color: isCurrent ? p.accent : p.text,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          if (song.isOnline) ...[
                            Icon(
                              Icons.cloud_rounded,
                              size: 15,
                              color: p.accent,
                              semanticLabel: 'Online',
                            ),
                            const SizedBox(width: 4),
                          ],
                          if (liked) ...[
                            Icon(
                              Icons.favorite_rounded,
                              size: 13,
                              color: p.accent,
                              semanticLabel: 'Curtida',
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              song.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(13, weight: 600, color: p.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isCurrent && player.isLoading)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: p.accent,
                      ),
                    ),
                  )
                else if (song.duration != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: Text(
                      formatDuration(song.duration!),
                      style: kStyle(13, weight: 700, color: p.muted),
                    ),
                  ),
                SongMenuButton(song: song, playlist: playlist),
              ],
            ),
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
    final lib = context.read<LibraryService>();
    final liked = lib.isLiked(song);
    final inLibrary = !song.isOnline && lib.byId(song.id) != null;
    return PopupMenuButton<String>(
      tooltip: 'Mais opções',
      iconSize: 22,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 180),
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(36, 44)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(Icons.more_vert_rounded, color: p.muted),
      onSelected: (v) async {
        final player = context.read<PlayerService>();
        switch (v) {
          case 'like':
            lib.toggleLike(song);
            showCuteSnack(
              context,
              lib.isLiked(song) ? 'Curtida ♡' : 'Tirada das curtidas',
            );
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
            if (context.mounted) {
              showCuteSnack(
                context,
                'Tirada da biblioteca (o arquivo continua no lugar).',
              );
            }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'like',
          child: Text(liked ? 'Descurtir' : 'Curtir'),
        ),
        const PopupMenuItem(value: 'queue', child: Text('Tocar depois')),
        const PopupMenuItem(
          value: 'playlist',
          child: Text('Pôr numa playlist'),
        ),
        if (playlist != null)
          const PopupMenuItem(
            value: 'unlist',
            child: Text('Tirar desta playlist'),
          ),
        if (inLibrary)
          const PopupMenuItem(
            value: 'remove',
            child: Text('Tirar da biblioteca'),
          ),
      ],
    );
  }
}

void _cycleTheme(BuildContext context) {
  final t = context.read<SettingsService>().nextTheme();
  showCuteSnack(context, 'Tema: ${t.name}');
}

/// Botão de trocar de tema: toque troca para o próximo, segure para escolher.
class ThemeSwitchButton extends StatelessWidget {
  const ThemeSwitchButton({super.key, this.size = 44});
  final double size;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return GlassIconButton(
      icon: Icons.palette_rounded,
      size: size,
      label:
          'Trocar tema (agora: ${settings.palette.name}). Segure para escolher',
      onPressed: () => _cycleTheme(context),
      onLongPress: () => showThemePicker(context),
    );
  }
}

/// Versão "cartão" do botão de tema, para a barra lateral do Windows.
class ThemeSwitchCard extends StatelessWidget {
  const ThemeSwitchCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final settings = context.watch<SettingsService>();
    return Tooltip(
      message: 'Trocar tema (clique com o botão direito para escolher)',
      child: Glass(
        radius: 16,
        blur: 0,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: () => _cycleTheme(context),
            onLongPress: () => showThemePicker(context),
            onSecondaryTap: () => showThemePicker(context),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: p.accentGradient,
                      boxShadow: [
                        BoxShadow(
                          color: p.accent.withValues(alpha: 0.5),
                          blurRadius: 14,
                          spreadRadius: -4,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.palette_rounded,
                      size: 18,
                      color: p.onAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tema',
                          style: kStyle(11, weight: 700, color: p.muted),
                        ),
                        Text(
                          settings.palette.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: kStyle(12.5, weight: 800, color: p.text),
                        ),
                      ],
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

Future<void> showThemePicker(BuildContext context) {
  final settings = context.read<SettingsService>();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Consumer<SettingsService>(
          builder: (ctx, s, _) => Glass(
            radius: 30,
            tint: ctx.kp.surface.withValues(alpha: 0.8),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Escolha o tema',
                  style: kStyle(
                    20,
                    weight: 600,
                    display: true,
                    color: ctx.kp.text,
                  ),
                ),
                const SizedBox(height: 8),
                for (final t in KawaiiThemes.all)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [t.blobs[0], t.accent, t.blobs[2]],
                        ),
                        border: Border.all(color: ctx.kp.glassEdge, width: 2),
                      ),
                    ),
                    title: Text(
                      t.name,
                      style: kStyle(15, weight: 800, color: ctx.kp.text),
                    ),
                    subtitle: Text(
                      t.tagline,
                      style: kStyle(12.5, weight: 600, color: ctx.kp.muted),
                    ),
                    trailing: s.palette.id == t.id
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: ctx.kp.accent,
                            semanticLabel: 'Tema atual',
                          )
                        : null,
                    onTap: () => settings.setTheme(t),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showCuteSnack(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        duration: const Duration(milliseconds: 1600),
      ),
    );
}

Future<String?> askPlaylistName(BuildContext context) {
  final controller = TextEditingController();
  final p = context.kp;
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        'Nova playlist',
        style: kStyle(22, weight: 600, display: true, color: p.text),
      ),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: const InputDecoration(hintText: 'Ex.: Sonecas fofas'),
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, controller.text),
          child: const Text('Criar'),
        ),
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
            Text(
              'Pôr em qual playlist?',
              style: kStyle(20, weight: 600, display: true, color: p.text),
            ),
            const SizedBox(height: 8),
            for (final name in lib.playlistNames)
              ListTile(
                leading: Icon(Icons.queue_music_rounded, color: p.accent),
                title: Text(
                  name,
                  style: kStyle(15, weight: 700, color: p.text),
                ),
                onTap: () => Navigator.pop(ctx, name),
              ),
            ListTile(
              leading: Icon(Icons.add_rounded, color: p.text),
              title: Text(
                'Criar nova playlist',
                style: kStyle(15, weight: 700, color: p.text),
              ),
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
  const EmptyBunny({
    super.key,
    required this.title,
    required this.message,
    this.action,
  });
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
      showCuteSnack(
        context,
        n == 1 ? 'Uma música nova chegou!' : '$n músicas novas chegaram!',
      );
    }
  } catch (e) {
    if (context.mounted) {
      showCuteSnack(context, 'Ops! Não consegui importar: $e');
    }
  }
}
