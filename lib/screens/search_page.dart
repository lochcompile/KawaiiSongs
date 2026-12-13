import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../services/remote_player.dart';
import '../services/settings_service.dart';
import '../models/song.dart';
import '../services/history_service.dart';
import '../services/library_service.dart';
import '../services/lyrics_search.dart';
import '../services/lyrics_service.dart';
import '../services/online_music.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';
import '../widgets/music_widgets.dart';

/// As abas da busca, como no YouTube Music: tudo, só músicas, álbuns...
enum SearchMode {
  all(null, 'Tudo', Icons.auto_awesome_rounded),
  songs(MusicFilter.songs, 'Músicas', Icons.music_note_rounded),
  albums(MusicFilter.albums, 'Álbuns', Icons.album_rounded),
  artists(MusicFilter.artists, 'Artistas', Icons.person_rounded),
  playlists(MusicFilter.playlists, 'Playlists', Icons.queue_music_rounded),
  videos(MusicFilter.videos, 'Clipes', Icons.smart_display_rounded),
  lyrics(null, 'Pela letra', Icons.lyrics_rounded);

  const SearchMode(this.filter, this.label, this.icon);
  final MusicFilter? filter;

  /// Em português (é a chave da tradução).
  final String label;
  final IconData icon;

  /// A aba que mostra só este tipo de resultado.
  static SearchMode? forKind(MusicKind k) => switch (k) {
    MusicKind.song => songs,
    MusicKind.video => videos,
    MusicKind.album => albums,
    MusicKind.artist => artists,
    MusicKind.playlist => playlists,
  };
}

/// Busca na biblioteca e no YouTube Music ao mesmo tempo: músicas, álbuns,
/// artistas, playlists e clipes, ou por um pedaço da letra.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.initialQuery});
  final String? initialQuery;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _controller = TextEditingController(
    text: widget.initialQuery ?? '',
  );
  late String _query = widget.initialQuery ?? '';
  SearchMode _mode = SearchMode.all;
  Timer? _debounce;
  MusicSearch _music = const MusicSearch();
  List<LyricHit> _hits = const [];
  bool _searching = false;
  Msg? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    if (_query.trim().isNotEmpty) {
      _searchOnline(_query);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<HistoryService>().recordSearch(_query);
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() => _query = v);
    _debounce?.cancel();
    // Pela letra esperamos mais: a pessoa costuma digitar uma frase inteira.
    final wait = _mode == SearchMode.lyrics ? 1100 : 600;
    _debounce = Timer(Duration(milliseconds: wait), () => _searchOnline(v));
  }

  void _onSubmitted(String v) {
    _debounce?.cancel();
    _searchOnline(v);
    if (_mode != SearchMode.lyrics) {
      context.read<HistoryService>().recordSearch(v);
    }
  }

  void _setMode(SearchMode m) {
    if (m == _mode) return;
    setState(() {
      _mode = m;
      _music = const MusicSearch();
      _hits = const [];
    });
    _searchOnline(_query);
  }

  Future<void> _searchOnline(String q) async {
    final source = context.read<OnlineMusic?>();
    if (source == null) return;
    final lyrics = context.read<LyricsService>();
    final req = ++_request;
    if (q.trim().isEmpty ||
        (_mode == SearchMode.lyrics && q.trim().length < 6)) {
      setState(() {
        _music = const MusicSearch();
        _hits = const [];
        _searching = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _searching = true;
      _error = null;
    });
    try {
      if (_mode == SearchMode.lyrics) {
        final hits = await searchByLyrics(q, online: source, lyrics: lyrics);
        if (!mounted || req != _request) return;
        setState(() {
          _hits = hits;
          _searching = false;
        });
      } else {
        final results = await source.searchMusic(q, filter: _mode.filter);
        if (!mounted || req != _request) return;
        setState(() {
          _music = results;
          _searching = false;
        });
      }
    } catch (e) {
      if (!mounted || req != _request) return;
      debugPrint('KawaiiSongs: busca online falhou: $e');
      setState(() {
        _searching = false;
        _error = const Msg(
          'Não consegui falar com o YouTube Music. Confira a internet e tente de novo.',
        );
      });
    }
  }

  void _setQuery(String q) {
    _controller.text = q;
    _debounce?.cancel();
    setState(() => _query = q);
    _searchOnline(q);
    if (q.trim().isNotEmpty && _mode != SearchMode.lyrics) {
      context.read<HistoryService>().recordSearch(q);
    }
  }

  /// Tocar um resultado: o histórico guarda que essa busca levou a ela.
  void _play(List<Song> list, int i) {
    if (_mode != SearchMode.lyrics) {
      context.read<HistoryService>().recordSearch(_query, picked: list[i]);
    }
    context.read<PlayerService>().playQueue(list, start: i);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final history = context.watch<HistoryService>();
    final lyricsMode = _mode == SearchMode.lyrics;
    final showLocal = _mode == SearchMode.all || _mode == SearchMode.songs;
    final local = showLocal ? lib.search(_query) : const <Song>[];
    final hasQuery = _query.trim().isNotEmpty;
    final recent = history.searches.take(8).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 30, 14, 24),
      children: [
        PageBanner(
          title: context.tr('Buscar'),
          subtitle: context.tr('no YouTube Music e nas suas músicas'),
          critter: CritterKind.cat,
        ),
        const SizedBox(height: 14),
        Panel(
          radius: 24,
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            onSubmitted: _onSubmitted,
            textInputAction: TextInputAction.search,
            style: kStyle(16, weight: 700, color: p.text),
            decoration: InputDecoration(
              hintText: lyricsMode
                  ? context.tr('Um pedacinho da letra…')
                  : context.tr('Músicas, álbuns, artistas…'),
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              prefixIcon: Icon(
                lyricsMode ? Icons.lyrics_rounded : Icons.search_rounded,
                color: p.ink,
              ),
              suffixIcon: !hasQuery
                  ? null
                  : IconButton(
                      tooltip: context.tr('Limpar'),
                      icon: Icon(Icons.close_rounded, color: p.ink),
                      onPressed: () => _setQuery(''),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in SearchMode.values)
              KawaiiChip(
                label: context.tr(m.label),
                icon: m.icon,
                selected: _mode == m,
                onTap: () => _setMode(m),
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (!hasQuery) ...[
          if (lyricsMode)
            EmptyBunny(
              title: context.tr('Lembra só de um pedaço?'),
              message: context.tr(
                'Digite a parte da letra que você lembra, do jeitinho que '
                'cantaria. Eu procuro e mostro onde ela aparece na letra.',
              ),
            )
          else ...[
            if (recent.isNotEmpty) ...[
              SectionTitle(context.tr('Buscas recentes')),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in recent)
                    KawaiiChip(
                      label: e.query,
                      icon: Icons.history_rounded,
                      selected: false,
                      onTap: () => _setQuery(e.query),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              SectionTitle(context.tr('Ideias')),
              const SizedBox(height: 8),
            ],
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final q in const [
                  'lofi fofinho',
                  'kawaii future bass',
                  'city pop',
                  'anime',
                  'k-pop',
                  'mpb',
                ])
                  KawaiiChip(
                    label: q,
                    icon: Icons.search_rounded,
                    selected: false,
                    onTap: () => _setQuery(q),
                  ),
              ],
            ),
            if (recent.isEmpty)
              EmptyBunny(
                title: context.tr('O que vamos ouvir?'),
                message: context.tr(
                  'Busque na sua biblioteca e no YouTube Music,\nsem anúncios e sem precisar de conta.',
                ),
              ),
          ],
        ] else ...[
          if (local.isNotEmpty) ...[
            SectionTitle(context.tr('Na sua biblioteca')),
            const SizedBox(height: 8),
            for (final (i, s) in local.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: SongTile(song: s, onTap: () => _play(local, i)),
              ),
            const SizedBox(height: 14),
          ],
          SectionTitle(
            lyricsMode
                ? context.tr('Aparece na letra')
                : _fromSpotify(context)
                ? 'Spotify'
                : context.tr('YouTube Music'),
            trailing: _searching
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: p.ink,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                _error!.of(context),
                style: kStyle(14, weight: 700, color: p.muted),
              ),
            )
          else if (lyricsMode)
            ..._lyricsResults(context)
          else if (!_searching && _music.isEmpty && local.isEmpty)
            EmptyBunny(
              title: context.tr('Nadinha encontrado'),
              message: context.tr('Nada com "{q}". Tente outro nome?', {
                'q': _query,
              }),
            )
          else if (_mode == SearchMode.all)
            ..._allResults(context)
          else
            ..._filteredResults(context),
        ],
      ],
    );
  }

  /// "Tudo": o melhor resultado e uma prateleira de cada tipo.
  List<Widget> _allResults(BuildContext context) {
    final top = _music.top;
    return [
      if (top != null) ...[
        TopResultCard(item: top, onPlay: () => _play([top.song!], 0)),
        const SizedBox(height: 12),
      ],
      for (final sec in _music.sections) ..._section(context, sec),
    ];
  }

  /// No modo Spotify (Android), a busca vem do Spotify.
  bool _fromSpotify(BuildContext context) {
    final remotes = context.read<Map<PlayVia, RemotePlayer>>();
    return remotes.containsKey(PlayVia.spotify) &&
        context.watch<SettingsService>().playVia == PlayVia.spotify;
  }

  List<Widget> _section(BuildContext context, MusicSection sec) {
    if (sec.items.isEmpty) return const [];
    final kinds = <MusicKind, int>{};
    for (final i in sec.items) {
      kinds.update(i.kind, (n) => n + 1, ifAbsent: () => 1);
    }
    final kind = kinds.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    final more = SearchMode.forKind(kind);
    final asList = kind == MusicKind.song;
    final songs = sec.songs;
    // Prateleira sem título: o nome do tipo ("Clipes", "Artistas"...).
    final title = sec.title.isNotEmpty
        ? sec.title
        : (more == null ? '' : context.tr(more.label));
    return [
      if (title.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          child: SectionTitle(
            title,
            trailing: more == null
                ? null
                : SectionLink(
                    context.tr('Ver tudo'),
                    onTap: () => _setMode(more),
                  ),
          ),
        ),
      if (asList)
        for (final it in sec.items.take(5))
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: it.song != null
                ? SongTile(
                    song: it.song!,
                    onTap: () => _play(songs, songs.indexOf(it.song!)),
                  )
                : MusicItemTile(item: it),
          )
      else
        MusicCardRow(items: sec.items, onPlay: _play),
      const SizedBox(height: 8),
    ];
  }

  /// Uma aba só (músicas, álbuns...): uma lista simples.
  List<Widget> _filteredResults(BuildContext context) {
    final items = _music.items;
    final songs = [
      for (final i in items)
        if (i.song != null) i.song!,
    ];
    return [
      for (final it in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: it.song != null
              ? SongTile(
                  song: it.song!,
                  onTap: () => _play(songs, songs.indexOf(it.song!)),
                )
              : MusicItemTile(item: it),
        ),
    ];
  }

  List<Widget> _lyricsResults(BuildContext context) {
    final p = context.kp;
    if (_query.trim().length < 6) {
      return [
        Text(
          context.tr('Digite um pouquinho mais da letra…'),
          style: kStyle(14, weight: 700, color: p.muted),
        ),
      ];
    }
    if (_searching && _hits.isEmpty) {
      return [
        Text(
          context.tr('Procurando e conferindo as letras…'),
          style: kStyle(14, weight: 700, color: p.muted),
        ),
      ];
    }
    if (_hits.isEmpty) {
      return [
        EmptyBunny(
          title: context.tr('Nadinha encontrado'),
          message: context.tr(
            'Não achei essa letra. Tente outro pedaço, ou do jeito que a música canta.',
          ),
        ),
      ];
    }
    final songs = [for (final h in _hits) h.song];
    final verified = _hits.where((h) => h.verified).length;
    return [
      if (verified == 0)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            context.tr(
              'Não consegui conferir nas letras, mas o YouTube achou estas:',
            ),
            style: kStyle(13.5, weight: 700, color: p.muted),
          ),
        ),
      for (final (i, h) in _hits.indexed) ...[
        if (verified > 0 && i == verified)
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
            child: SectionTitle(context.tr('Talvez seja uma destas')),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: SongTile(
            song: h.song,
            note: h.line == null ? null : '“${h.line}”',
            onTap: () => _play(songs, i),
          ),
        ),
      ],
    ];
  }
}
