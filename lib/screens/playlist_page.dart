import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import '../services/app_log.dart';
import '../services/library_service.dart';
import '../services/online_music.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/player_widgets.dart';

/// Cria uma playlist (pedindo o nome) e abre a página dela, já com a busca
/// para pôr músicas.
Future<void> createPlaylistAndOpen(BuildContext context) async {
  final name = await askPlaylistName(context);
  if (name == null || !context.mounted) return;
  if (!context.read<LibraryService>().createPlaylist(name)) return;
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => PlaylistPage(name: name, startAdding: true),
    ),
  );
}

/// Uma playlist: capa com as capinhas das músicas, tocar/misturar, pôr
/// músicas (busca), mudar a ordem arrastando, tirar deslizando e sugestões.
class PlaylistPage extends StatefulWidget {
  const PlaylistPage({super.key, required this.name, this.startAdding = false});
  final String name;

  /// Abre a busca de músicas assim que a página aparece (playlist nova).
  final bool startAdding;

  @override
  State<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends State<PlaylistPage> {
  late String _name = widget.name;
  List<Song> _suggestions = const [];
  bool _loadingSuggestions = false;
  int _round = 0;

  @override
  void initState() {
    super.initState();
    if (widget.startAdding) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _add();
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _suggest();
    });
  }

  Future<void> _add() async {
    await showAddSongs(context, _name);
    if (mounted && _suggestions.isEmpty) _suggest();
  }

  /// Sugestões: parecidas com músicas da playlist (sorteadas a cada vez).
  Future<void> _suggest() async {
    final online = context.read<OnlineMusic?>();
    final lib = context.read<LibraryService>();
    final songs = lib.playlist(_name);
    if (online == null || songs.isEmpty || _loadingSuggestions) return;
    setState(() => _loadingSuggestions = true);
    final round = ++_round;
    final rnd = math.Random();
    final seeds = ([...songs]..shuffle(rnd)).take(2).toList();
    final found = <Song>[];
    for (final s in seeds) {
      try {
        final vid = s.videoId;
        found.addAll(
          vid != null && vid.startsWith('spotify:')
              ? await online.related(vid)
              : await online.search(s.artist),
        );
      } catch (e) {
        appLog.add('Playlist', 'sugestões: $e');
      }
    }
    if (!mounted || round != _round) return;
    final have = {for (final s in lib.playlist(_name)) s.id};
    final seen = <String>{};
    final fresh = [
      for (final s in found..shuffle(rnd))
        if (!have.contains(s.id) && seen.add(s.id)) s,
    ];
    setState(() {
      _suggestions = fresh.take(6).toList();
      _loadingSuggestions = false;
    });
  }

  Future<void> _rename() async {
    final lib = context.read<LibraryService>();
    final n = await askPlaylistName(context, initial: _name);
    if (n == null || !mounted) return;
    if (lib.renamePlaylist(_name, n)) setState(() => _name = n);
  }

  Future<void> _delete() async {
    final lib = context.read<LibraryService>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Apagar "{name}"?', {'name': _name})),
        content: Text(context.tr('As músicas continuam na sua biblioteca.')),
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
    if (ok == true && mounted) {
      lib.deletePlaylist(_name);
      Navigator.pop(context);
    }
  }

  void _remove(Song s, int index) {
    final lib = context.read<LibraryService>();
    lib.removeFromPlaylist(_name, s);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Critter(CritterKind.bunny, size: 26),
            const SizedBox(width: 8),
            Expanded(
              child: Text(context.tr('Tirada de "{name}".', {'name': _name})),
            ),
          ],
        ),
        duration: const Duration(seconds: 3),
        action: SnackBarAction(
          label: context.tr('Desfazer'),
          onPressed: () => lib.insertIntoPlaylist(_name, index, s),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final songs = lib.playlist(_name);
    final hasOnline = context.read<OnlineMusic?>() != null;
    return KawaiiBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: p.ink,
          actions: [
            IconButton(
              tooltip: context.tr('Renomear playlist'),
              icon: Icon(Icons.edit_rounded, color: p.ink),
              onPressed: _rename,
            ),
            IconButton(
              tooltip: context.tr('Apagar playlist'),
              icon: Icon(Icons.delete_outline_rounded, color: p.ink),
              onPressed: _delete,
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    sliver: SliverToBoxAdapter(
                      child: _Header(
                        name: _name,
                        songs: songs,
                        onRename: _rename,
                        onPlay: songs.isEmpty
                            ? null
                            : () => player.playQueue(songs),
                        onShuffle: songs.isEmpty
                            ? null
                            : () {
                                if (!player.shuffle) player.toggleShuffle();
                                player.playQueue(songs);
                              },
                        onAdd: _add,
                      ),
                    ),
                  ),
                  if (songs.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyBunny(
                        title: context.tr('Playlist vazinha'),
                        message: hasOnline
                            ? context.tr(
                                'Procure músicas no Spotify ou na sua '
                                'biblioteca e toque no + para pôr aqui.',
                              )
                            : context.tr(
                                'Toque no + para pôr músicas da sua '
                                'biblioteca aqui.',
                              ),
                        action: PillButton(
                          icon: Icons.add_rounded,
                          label: context.tr('Adicionar músicas'),
                          onPressed: _add,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverReorderableList(
                        itemCount: songs.length,
                        onReorderItem: (from, to) {
                          final list = [...songs];
                          list.insert(to, list.removeAt(from));
                          lib.reorderPlaylist(_name, list);
                        },
                        proxyDecorator: (child, _, _) => Material(
                          type: MaterialType.transparency,
                          child: child,
                        ),
                        itemBuilder: (context, i) {
                          final s = songs[i];
                          return Dismissible(
                            key: ValueKey('pl-${s.id}'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 22),
                              margin: const EdgeInsets.only(bottom: 9),
                              decoration: BoxDecoration(
                                color: p.soft,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Icon(
                                Icons.playlist_remove_rounded,
                                color: p.ink,
                              ),
                            ),
                            onDismissed: (_) => _remove(s, i),
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: SongTile(
                                      song: s,
                                      playlist: _name,
                                      onTap: () =>
                                          player.playQueue(songs, start: i),
                                    ),
                                  ),
                                  ReorderableDragStartListener(
                                    index: i,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Icon(
                                        Icons.drag_indicator_rounded,
                                        color: p.muted,
                                        semanticLabel: context.tr(
                                          'Arrastar para mudar a ordem',
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  if (songs.isNotEmpty && hasOnline)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        14,
                        16,
                        bottomGap(context),
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _Suggestions(
                          songs: _suggestions,
                          loading: _loadingSuggestions,
                          onMore: _suggest,
                          onAdd: (s) {
                            lib.addToPlaylist(_name, s);
                            setState(
                              () => _suggestions = [
                                for (final x in _suggestions)
                                  if (x.id != s.id) x,
                              ],
                            );
                          },
                          onPlay: (s) => player.playQueue([s]),
                        ),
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

/// Tempo total: "1 h 5 min" ou "23 min".
String totalTime(BuildContext context, Duration d) {
  final m = (d.inSeconds / 60).round();
  if (m < 60) return context.tr('{m} min', {'m': m});
  return context.tr('{h} h {m} min', {'h': m ~/ 60, 'm': m % 60});
}

class _Header extends StatelessWidget {
  const _Header({
    required this.name,
    required this.songs,
    required this.onRename,
    required this.onPlay,
    required this.onShuffle,
    required this.onAdd,
  });
  final String name;
  final List<Song> songs;
  final VoidCallback onRename;
  final VoidCallback? onPlay;
  final VoidCallback? onShuffle;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final total = songs.fold(
      Duration.zero,
      (sum, s) => sum + (s.duration ?? Duration.zero),
    );
    return Column(
      children: [
        PlaylistCollage(songs: songs, size: 190),
        const SizedBox(height: 14),
        Semantics(
          button: true,
          label: context.tr('Renomear playlist'),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onRename,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                name,
                textAlign: TextAlign.center,
                style: kStyle(28, weight: 600, display: true, color: p.text),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          [
            context.songs(songs.length),
            if (total > Duration.zero) totalTime(context, total),
          ].join(' • '),
          style: kStyle(13.5, weight: 800, color: p.muted),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            PillButton(
              icon: Icons.add_rounded,
              label: context.tr('Adicionar'),
              filled: false,
              onPressed: onAdd,
            ),
            const SizedBox(width: 6),
            IconButton(
              tooltip: context.tr('Misturar'),
              iconSize: 28,
              icon: Icon(Icons.shuffle_rounded, color: p.ink),
              onPressed: onShuffle,
            ),
            const SizedBox(width: 6),
            Tooltip(
              message: context.tr('Tocar'),
              child: Material(
                color: onPlay == null ? p.soft : p.accent,
                shape: CircleBorder(side: BorderSide(color: p.ink, width: 2.5)),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onPlay,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      size: 34,
                      color: p.onAccent,
                      semanticLabel: context.tr('Tocar'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A capa da playlist: as capinhas das 4 primeiras músicas (ou um bichinho,
/// se está vazia), com fita, igual a uma foto colada no caderno.
class PlaylistCollage extends StatelessWidget {
  const PlaylistCollage({super.key, required this.songs, this.size = 160});
  final List<Song> songs;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final seen = <String>{};
    final picks = [
      for (final s in songs)
        if (seen.add(s.thumbnail ?? s.id)) s,
    ].take(4).toList();
    Widget art(double inner) {
      if (picks.isEmpty) {
        return ColoredBox(
          color: p.cover(2),
          child: Center(child: Critter(CritterKind.cat, size: inner * 0.55)),
        );
      }
      if (picks.length < 4) {
        return SongCover.forSong(
          picks.first,
          size: inner,
          radius: 0,
          border: false,
        );
      }
      final half = inner / 2;
      return Column(
        children: [
          for (final row in [picks.sublist(0, 2), picks.sublist(2, 4)])
            Row(
              children: [
                for (final s in row)
                  SongCover.forSong(s, size: half, radius: 0, border: false),
              ],
            ),
        ],
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Transform.rotate(
          angle: -0.025,
          child: Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.paper,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.ink, width: 2.5),
              boxShadow: [
                BoxShadow(color: p.shade, offset: const Offset(4, 5)),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: LayoutBuilder(
                builder: (_, c) => art(c.biggest.shortestSide),
              ),
            ),
          ),
        ),
        const Positioned(top: -10, child: Tape(angle: 0.06, width: 70)),
        Positioned(
          right: -10,
          bottom: -8,
          child: Critter(CritterKind.bunny, size: size * 0.24),
        ),
      ],
    );
  }
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.songs,
    required this.loading,
    required this.onMore,
    required this.onAdd,
    required this.onPlay,
  });
  final List<Song> songs;
  final bool loading;
  final VoidCallback onMore;
  final void Function(Song) onAdd;
  final void Function(Song) onPlay;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const DoodleIcon(Doodle.spark, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                context.tr('Sugestões para esta playlist'),
                style: kStyle(19, weight: 600, display: true, color: p.text),
              ),
            ),
            IconButton(
              tooltip: context.tr('Outras sugestões'),
              icon: Icon(Icons.refresh_rounded, color: p.ink),
              onPressed: loading ? null : onMore,
            ),
          ],
        ),
        Text(
          context.tr('Parecidas com o que já está aqui.'),
          style: kStyle(13, weight: 700, color: p.muted),
        ),
        const SizedBox(height: 8),
        if (loading && songs.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(color: p.ink, strokeWidth: 3),
            ),
          )
        else if (songs.isEmpty)
          Text(
            context.tr('Nada por agora. Toque em ↻ para tentar de novo.'),
            style: kStyle(13, weight: 700, color: p.muted),
          )
        else
          for (final s in songs)
            _AddRow(
              song: s,
              added: false,
              onToggle: () => onAdd(s),
              onTap: () => onPlay(s),
            ),
      ],
    );
  }
}

/// Uma música com o botão "+" (pôr) ou "✓" (já está; tocar tira).
class _AddRow extends StatelessWidget {
  const _AddRow({
    required this.song,
    required this.added,
    required this.onToggle,
    this.onTap,
  });
  final Song song;
  final bool added;
  final VoidCallback onToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap ?? onToggle,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            SongCover.forSong(song, size: 46, radius: 11),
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
                  Text(
                    song.artistIn(context),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: kStyle(13, weight: 600, color: p.muted),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: added
                  ? context.tr('Tirar da playlist')
                  : context.tr('Pôr na playlist'),
              onPressed: onToggle,
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (c, a) =>
                    ScaleTransition(scale: a, child: c),
                child: Icon(
                  added
                      ? Icons.check_circle_rounded
                      : Icons.add_circle_outline_rounded,
                  key: ValueKey(added),
                  size: 30,
                  color: added ? p.accent : p.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A gaveta para pôr músicas na playlist: busca no Spotify e na biblioteca;
/// sem busca, mostra as curtidas e as tocadas há pouco.
Future<void> showAddSongs(BuildContext context, String playlist) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AddSongsSheet(playlist: playlist),
  );
}

class _AddSongsSheet extends StatefulWidget {
  const _AddSongsSheet({required this.playlist});
  final String playlist;

  @override
  State<_AddSongsSheet> createState() => _AddSongsSheetState();
}

class _AddSongsSheetState extends State<_AddSongsSheet> {
  final _query = TextEditingController();
  Timer? _debounce;
  List<Song> _online = const [];
  bool _searching = false;
  Object? _error;
  int _added = 0;
  int _ask = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String q) {
    setState(() {});
    _debounce?.cancel();
    final online = context.read<OnlineMusic?>();
    if (online == null || q.trim().length < 2) {
      setState(() {
        _online = const [];
        _searching = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      final ask = ++_ask;
      setState(() {
        _searching = true;
        _error = null;
      });
      try {
        final r = await online.search(q.trim());
        if (!mounted || ask != _ask) return;
        setState(() {
          _online = r;
          _searching = false;
        });
      } catch (e) {
        if (!mounted || ask != _ask) return;
        setState(() {
          _error = e;
          _searching = false;
        });
      }
    });
  }

  /// Da biblioteca: arquivos do aparelho e as online curtidas ou tocadas.
  List<Song> _local(LibraryService lib, String q) {
    final k = q.toLowerCase();
    final seen = <String>{};
    return [
      for (final s in [...lib.search(q), ...lib.likedSongs, ...lib.recentSongs])
        if ((s.title.toLowerCase().contains(k) ||
                s.artist.toLowerCase().contains(k)) &&
            seen.add(s.id))
          s,
    ].take(8).toList();
  }

  void _toggle(Song s) {
    final lib = context.read<LibraryService>();
    setState(() {
      if (lib.inPlaylist(widget.playlist, s)) {
        lib.removeFromPlaylist(widget.playlist, s);
        _added--;
      } else {
        lib.addToPlaylist(widget.playlist, s);
        _added++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final q = _query.text.trim();
    final local = q.isEmpty ? const <Song>[] : _local(lib, q);
    final localIds = {for (final s in local) s.id};
    final sections = <(String, List<Song>)>[
      if (q.isEmpty) ...[
        (context.tr('Suas curtidas'), lib.likedSongs.take(20).toList()),
        (context.tr('Tocadas há pouco'), lib.recentSongs.take(12).toList()),
      ] else ...[
        (context.tr('Na sua biblioteca'), local),
        (
          context.tr('No Spotify'),
          [
            for (final s in _online)
              if (!localIds.contains(s.id)) s,
          ],
        ),
      ],
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 10, 4),
              child: Row(
                children: [
                  const Critter(CritterKind.chick, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr('Adicionar músicas'),
                          style: kStyle(
                            20,
                            weight: 600,
                            display: true,
                            color: p.text,
                          ),
                        ),
                        Text(
                          _added > 0
                              ? context.tr('{n} novas em "{name}"', {
                                  'n': _added,
                                  'name': widget.playlist,
                                })
                              : context.tr('em "{name}"', {
                                  'name': widget.playlist,
                                }),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: kStyle(13, weight: 700, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(context.tr('Pronto')),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                controller: _query,
                autofocus: lib.likedSongs.isEmpty && lib.recentSongs.isEmpty,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: context.read<OnlineMusic?>() == null
                      ? context.tr('Procurar na biblioteca')
                      : context.tr('Procurar música ou artista'),
                  prefixIcon: Icon(Icons.search_rounded, color: p.ink),
                  suffixIcon: q.isEmpty
                      ? null
                      : IconButton(
                          tooltip: context.tr('Limpar'),
                          icon: Icon(Icons.close_rounded, color: p.ink),
                          onPressed: () {
                            _query.clear();
                            _changed('');
                          },
                        ),
                ),
                onChanged: _changed,
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(16, 6, 10, 24),
                children: [
                  for (final (title, list) in sections)
                    if (list.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 2),
                        child: Text(
                          title,
                          style: kStyle(15, weight: 900, color: p.ink),
                        ),
                      ),
                      for (final s in list)
                        _AddRow(
                          song: s,
                          added: lib.inPlaylist(widget.playlist, s),
                          onToggle: () => _toggle(s),
                        ),
                    ],
                  if (_searching)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: p.ink,
                          strokeWidth: 3,
                        ),
                      ),
                    )
                  else if (_error != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        context.tr(
                          'A busca no Spotify não respondeu. Tente de novo.',
                        ),
                        textAlign: TextAlign.center,
                        style: kStyle(13.5, weight: 800, color: p.ink),
                      ),
                    )
                  else if (sections.every((s) => s.$2.isEmpty))
                    Padding(
                      padding: const EdgeInsets.only(top: 24),
                      child: Text(
                        q.isEmpty
                            ? context.tr(
                                'Digite o nome de uma música ou artista.',
                              )
                            : context.tr('Nada encontrado.'),
                        textAlign: TextAlign.center,
                        style: kStyle(14, weight: 800, color: p.muted),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
