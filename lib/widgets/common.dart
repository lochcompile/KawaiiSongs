import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import '../services/library_service.dart';
import '../services/player_service.dart';
import '../services/settings_service.dart';
import '../theme/kawaii_theme.dart';
import 'art.dart';
import 'doodle.dart';
import 'music_widgets.dart' show canBrowseSong, openArtist, openSongAlbum;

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

/// Link pequeno na cor do traço, ao lado do título de uma seção.
class SectionLink extends StatelessWidget {
  const SectionLink(this.text, {super.key, this.onTap});
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final label = Text(
      text,
      style: kStyle(12.5, weight: 900, color: context.kp.ink),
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
    return Semantics(
      selected: selected,
      child: InkButton(
        label: label,
        onPressed: onTap,
        fill: selected ? p.soft : p.paper,
        shadow: selected,
        borderWidth: 2,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: p.ink),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kStyle(13, weight: 800, color: p.text),
              ),
            ),
          ],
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
    final fg = filled ? p.onAccent : p.ink;
    return InkButton(
      onPressed: onPressed,
      label: label,
      fill: filled ? p.accent : p.paper,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: kStyle(14.5, weight: 900, color: fg),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pílula com a duração da música (com traço).
class DurationPill extends StatelessWidget {
  const DurationPill(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: p.ink, width: 1.5),
      ),
      child: Text(text, style: kStyle(11.5, weight: 900, color: p.ink)),
    );
  }
}

/// Uma linha de música (caixinha com traço): capinha, título, artista, duração e menu.
class SongTile extends StatelessWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.playlist,
    this.coverSize = 48,
    this.note,
    this.onDismiss,
  });

  final Song song;
  final VoidCallback onTap;

  /// Uma linha a mais embaixo (ex.: por que foi sugerida).
  final String? note;

  /// Mostra um "x" para tirar a música das sugestões.
  final VoidCallback? onDismiss;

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
    return Panel(
      radius: 16,
      fill: isCurrent ? p.soft : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashColor: p.ink.withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 7, 0, 7),
            child: Row(
              children: [
                SongCover.forSong(
                  song,
                  size: coverSize,
                  radius: 12,
                  bounce: isCurrent && player.isPlaying,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: kStyle(14.5, weight: 900, color: p.text),
                      ),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          if (song.isOnline) ...[
                            Icon(
                              Icons.cloud_outlined,
                              size: 15,
                              color: p.ink,
                              semanticLabel: context.tr('Online'),
                            ),
                            const SizedBox(width: 4),
                          ],
                          if (liked) ...[
                            Icon(
                              Icons.favorite_rounded,
                              size: 13,
                              color: p.accent,
                              semanticLabel: context.tr('Curtida'),
                            ),
                            const SizedBox(width: 4),
                          ],
                          Flexible(
                            child: Text(
                              song.artistIn(context),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: kStyle(13, weight: 600, color: p.muted),
                            ),
                          ),
                        ],
                      ),
                      if (note != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              const DoodleIcon(Doodle.spark, size: 12),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  note!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: kStyle(
                                    11.5,
                                    weight: 800,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
                        color: p.ink,
                      ),
                    ),
                  )
                else if (song.duration != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: DurationPill(formatDuration(song.duration!)),
                  ),
                if (onDismiss != null)
                  IconButton(
                    tooltip: context.tr('Não curti, tirar das sugestões'),
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 19, color: p.muted),
                    onPressed: onDismiss,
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
    final browse = canBrowseSong(context, song);
    return PopupMenuButton<String>(
      tooltip: context.tr('Mais opções'),
      iconSize: 22,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 180),
      style: const ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(36, 44)),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(Icons.more_vert_rounded, color: p.ink),
      onSelected: (v) async {
        final player = context.read<PlayerService>();
        switch (v) {
          case 'like':
            lib.toggleLike(song);
            showCuteSnack(
              context,
              lib.isLiked(song)
                  ? context.tr('Curtida ♡')
                  : context.tr('Tirada das curtidas'),
            );
          case 'queue':
            player.addToQueue(song);
            showCuteSnack(context, context.tr('Adicionada à fila!'));
          case 'playlist':
            await showAddToPlaylist(context, song);
          case 'album':
            await openSongAlbum(context, song);
          case 'artist':
            openArtist(context, song.artist);
          case 'unlist':
            lib.removeFromPlaylist(playlist!, song);
          case 'remove':
            player.removeFromLibrary(song);
            lib.removeSong(song);
            if (context.mounted) {
              showCuteSnack(
                context,
                context.tr(
                  'Tirada da biblioteca (o arquivo continua no lugar).',
                ),
              );
            }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'like',
          child: Text(liked ? context.tr('Descurtir') : context.tr('Curtir')),
        ),
        PopupMenuItem(value: 'queue', child: Text(context.tr('Tocar depois'))),
        PopupMenuItem(
          value: 'playlist',
          child: Text(context.tr('Pôr numa playlist')),
        ),
        if (browse) ...[
          PopupMenuItem(value: 'album', child: Text(context.tr('Ver álbum'))),
          if (song.artist != Song.unknownArtist)
            PopupMenuItem(
              value: 'artist',
              child: Text(context.tr('Ver artista')),
            ),
        ],
        if (playlist != null)
          PopupMenuItem(
            value: 'unlist',
            child: Text(context.tr('Tirar desta playlist')),
          ),
        if (inLibrary)
          PopupMenuItem(
            value: 'remove',
            child: Text(context.tr('Tirar da biblioteca')),
          ),
      ],
    );
  }
}

/// O espaço no fim das telas: [extra] mais a altura do que fica por cima
/// lá embaixo (o menu e o mini player), para nada ficar escondido atrás.
double bottomGap(BuildContext context, [double extra = 24]) =>
    extra + MediaQuery.paddingOf(context).bottom;

/// O bichinho de um tema.
CritterKind critterFor(KawaiiPalette t) => switch (t.id) {
  'morango' || 'algodao' || 'morcego' => CritterKind.bunny,
  'lavanda' || 'sereia' || 'galaxia' => CritterKind.cat,
  'menta' || 'ceu' || 'chocolate' => CritterKind.bear,
  'mel' || 'limonada' => CritterKind.chick,
  'unicornio' => CritterKind.unicorn,
  'dragao' => CritterKind.dragon,
  'navi' => CritterKind.cat,
  'gotico' => CritterKind.bat,
  'saga' => CritterKind.bear,
  'magia' => CritterKind.owl,
  'rebelde' || 'capuz' => CritterKind.hoodBunny,
  'sapinho' => CritterKind.frog,
  _ => CritterKind.panda,
};

void _cycleTheme(BuildContext context) {
  final t = context.read<SettingsService>().nextTheme();
  showCuteSnack(
    context,
    context.tr('Tema: {name}', {'name': context.tr(t.name)}),
  );
}

/// Botão de trocar de tema: toque troca para o próximo, segure para escolher.
class ThemeSwitchButton extends StatelessWidget {
  const ThemeSwitchButton({super.key, this.size = 42});
  final double size;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsService>();
    return InkIconButton(
      icon: Icons.palette_rounded,
      size: size,
      label: context.tr('Trocar tema (agora: {name}). Segure para escolher', {
        'name': context.tr(settings.palette.name),
      }),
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
      message: context.tr(
        'Trocar tema (clique com o botão direito para escolher)',
      ),
      child: Panel(
        radius: 14,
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
                      color: p.accent,
                      border: Border.all(color: p.ink, width: 2.5),
                      boxShadow: inkShadow(p, x: 2, y: 3),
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
                          context.tr('Tema'),
                          style: kStyle(11, weight: 700, color: p.muted),
                        ),
                        Text(
                          context.tr(settings.palette.name),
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
          builder: (ctx, s, _) => Panel(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: ListView(
              shrinkWrap: true,
              children: [
                Text(
                  context.tr('Escolha o tema'),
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
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [t.covers[0], t.accent],
                        ),
                        border: Border.all(color: t.ink, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Critter(critterFor(t), size: 34),
                    ),
                    title: Text(
                      context.tr(t.name),
                      style: kStyle(15, weight: 800, color: ctx.kp.text),
                    ),
                    subtitle: Text(
                      context.tr(t.tagline),
                      style: kStyle(12.5, weight: 600, color: ctx.kp.muted),
                    ),
                    trailing: s.palette.id == t.id
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: ctx.kp.ink,
                            semanticLabel: context.tr('Tema atual'),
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
        content: Row(
          children: [
            const Critter(CritterKind.bunny, size: 26),
            const SizedBox(width: 8),
            Expanded(child: Text(text)),
          ],
        ),
        duration: const Duration(milliseconds: 1600),
      ),
    );
}

/// Pede o nome de uma playlist (nova, ou [initial] para renomear). Avisa na
/// hora se o nome está vazio ou já existe. Devolve o nome sem espaços nas
/// pontas, ou null se cancelou.
Future<String?> askPlaylistName(BuildContext context, {String? initial}) {
  final lib = context.read<LibraryService>();
  final controller = TextEditingController(text: initial);
  final p = context.kp;
  final ideas = [
    context.tr('Sonecas fofas'),
    context.tr('Pra dançar'),
    context.tr('Dia de chuva'),
    context.tr('Estudando'),
    context.tr('Favoritas da semana'),
  ];
  String? problem(String v) {
    final n = v.trim();
    if (n.isEmpty) return context.tr('Dê um nome para a playlist.');
    if (n != initial && lib.playlistNames.contains(n)) {
      return context.tr('Já existe uma playlist com esse nome.');
    }
    return null;
  }

  var tried = false;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final error = tried ? problem(controller.text) : null;
        void submit() {
          if (problem(controller.text) != null) {
            setState(() => tried = true);
            return;
          }
          Navigator.pop(ctx, controller.text.trim());
        }

        return AlertDialog(
          title: Row(
            children: [
              const Critter(CritterKind.bunny, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  initial == null
                      ? context.tr('Nova playlist')
                      : context.tr('Renomear playlist'),
                  style: kStyle(22, weight: 600, display: true, color: p.text),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                maxLength: 40,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: context.tr('Ex.: Sonecas fofas'),
                  errorText: error,
                  counterText: '',
                ),
                onChanged: (_) {
                  if (tried) setState(() {});
                },
                onSubmitted: (_) => submit(),
              ),
              if (initial == null) ...[
                const SizedBox(height: 12),
                Text(
                  context.tr('Ideias:'),
                  style: kStyle(12.5, weight: 800, color: p.muted),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final idea in ideas)
                      ActionChip(
                        label: Text(
                          idea,
                          style: kStyle(12.5, weight: 800, color: p.ink),
                        ),
                        onPressed: () => setState(() {
                          controller.text = idea;
                          controller.selection = TextSelection.collapsed(
                            offset: idea.length,
                          );
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(context.tr('Cancelar')),
            ),
            FilledButton(
              onPressed: submit,
              child: Text(
                initial == null ? context.tr('Criar') : context.tr('Salvar'),
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// "Pôr numa playlist": mostra as playlists (com ✓ nas que já têm a música)
/// e deixa criar uma nova já com ela.
Future<void> showAddToPlaylist(BuildContext context, Song song) async {
  final lib = context.read<LibraryService>();
  final p = context.kp;
  const newOne = '\u0000new';
  final chosen = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('Pôr em qual playlist?'),
                style: kStyle(20, weight: 600, display: true, color: p.text),
              ),
              const SizedBox(height: 2),
              Text(
                '${song.title} • ${song.artistIn(context)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: kStyle(13, weight: 700, color: p.muted),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: p.accent,
                  child: Icon(Icons.add_rounded, color: p.onAccent),
                ),
                title: Text(
                  context.tr('Criar nova playlist'),
                  style: kStyle(15, weight: 800, color: p.text),
                ),
                onTap: () => Navigator.pop(ctx, newOne),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final (i, name) in lib.playlistNames.indexed)
                      _PlaylistChoice(
                        name: name,
                        index: i,
                        has: lib.inPlaylist(name, song),
                        count: lib.playlist(name).length,
                        onTap: () => Navigator.pop(ctx, name),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (chosen == null || !context.mounted) return;
  var name = chosen;
  if (chosen == newOne) {
    final n = await askPlaylistName(context);
    if (n == null || !context.mounted) return;
    name = n;
    lib.createPlaylist(name);
  }
  final added = lib.addToPlaylist(name, song);
  if (context.mounted) {
    showCuteSnack(
      context,
      added
          ? context.tr('Guardada em "{name}"!', {'name': name})
          : context.tr('Já estava em "{name}".', {'name': name}),
    );
  }
}

class _PlaylistChoice extends StatelessWidget {
  const _PlaylistChoice({
    required this.name,
    required this.index,
    required this.has,
    required this.count,
    required this.onTap,
  });
  final String name;
  final int index;
  final bool has;
  final int count;
  final VoidCallback onTap;

  static const _kinds = [
    CritterKind.cat,
    CritterKind.panda,
    CritterKind.chick,
    CritterKind.bear,
    CritterKind.bunny,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: p.cover(index),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.ink, width: 2),
        ),
        child: Center(child: Critter(_kinds[index % _kinds.length], size: 28)),
      ),
      title: Text(name, style: kStyle(15, weight: 800, color: p.text)),
      subtitle: Text(
        context.songs(count),
        style: kStyle(12.5, weight: 700, color: p.muted),
      ),
      trailing: has
          ? Icon(
              Icons.check_circle_rounded,
              color: p.accent,
              semanticLabel: context.tr('Já está nesta playlist'),
            )
          : null,
      onTap: onTap,
    );
  }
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
            const Bunny(size: 104),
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
        n == 1
            ? context.tr('Uma música nova chegou!')
            : context.tr('{n} músicas novas chegaram!', {'n': n}),
      );
    }
  } catch (e) {
    if (context.mounted) {
      showCuteSnack(
        context,
        context.tr('Ops! Não consegui importar: {error}', {'error': e}),
      );
    }
  }
}

/// Faixa de título das páginas, com um bichinho espiando por cima da caixa.
/// Deixe ~30 px livres acima dela para as orelhinhas.
class PageBanner extends StatelessWidget {
  const PageBanner({
    super.key,
    required this.title,
    required this.subtitle,
    required this.critter,
    this.actions = const [],
  });
  final String title;
  final String subtitle;
  final CritterKind critter;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Panel(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      style: kStyle(12.5, weight: 800, color: p.muted),
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(
                        22,
                        weight: 600,
                        display: true,
                        color: p.text,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
              for (final (i, a) in actions.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                a,
              ],
            ],
          ),
        ),
        Positioned(
          top: -34,
          left: 14,
          child: PeekingCritters([critter], size: 40),
        ),
      ],
    );
  }
}
