import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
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

enum SearchMode { name, lyrics }

/// Busca na biblioteca e no YouTube Music ao mesmo tempo, pelo nome ou por
/// um pedaço da letra.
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
  SearchMode _mode = SearchMode.name;
  Timer? _debounce;
  List<Song> _online = const [];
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
    if (_mode == SearchMode.name) {
      context.read<HistoryService>().recordSearch(v);
    }
  }

  void _setMode(SearchMode m) {
    if (m == _mode) return;
    setState(() {
      _mode = m;
      _online = const [];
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
        _online = const [];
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
        final results = await source.search(q);
        if (!mounted || req != _request) return;
        setState(() {
          _online = results;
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
    if (q.trim().isNotEmpty && _mode == SearchMode.name) {
      context.read<HistoryService>().recordSearch(q);
    }
  }

  /// Tocar um resultado: o histórico guarda que essa busca levou a ela.
  void _play(List<Song> list, int i) {
    if (_mode == SearchMode.name) {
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
    final local = lyricsMode ? const <Song>[] : lib.search(_query);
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
                  : context.tr('Músicas, artistas, climas…'),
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
            KawaiiChip(
              label: context.tr('Nome ou artista'),
              icon: Icons.music_note_rounded,
              selected: !lyricsMode,
              onTap: () => _setMode(SearchMode.name),
            ),
            KawaiiChip(
              label: context.tr('Pela letra'),
              icon: Icons.lyrics_rounded,
              selected: lyricsMode,
              onTap: () => _setMode(SearchMode.lyrics),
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
          else if (!_searching && _online.isEmpty && local.isEmpty)
            EmptyBunny(
              title: context.tr('Nadinha encontrado'),
              message: context.tr('Nada com "{q}". Tente outro nome?', {
                'q': _query,
              }),
            )
          else
            for (final (i, s) in _online.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: SongTile(song: s, onTap: () => _play(_online, i)),
              ),
        ],
      ],
    );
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
