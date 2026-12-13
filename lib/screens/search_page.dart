import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/song.dart';
import '../services/library_service.dart';
import '../services/online_music.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';

/// Busca na biblioteca e no YouTube Music ao mesmo tempo.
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
  Timer? _debounce;
  List<Song> _online = const [];
  bool _searching = false;
  String? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    if (_query.trim().isNotEmpty) _searchOnline(_query);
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
    _debounce = Timer(
      const Duration(milliseconds: 600),
      () => _searchOnline(v),
    );
  }

  Future<void> _searchOnline(String q) async {
    final source = context.read<OnlineMusic?>();
    if (source == null) return;
    final req = ++_request;
    if (q.trim().isEmpty) {
      setState(() {
        _online = const [];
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
      final results = await source.search(q);
      if (!mounted || req != _request) return;
      setState(() {
        _online = results;
        _searching = false;
      });
    } catch (e) {
      if (!mounted || req != _request) return;
      debugPrint('KawaiiSongs: busca online falhou: $e');
      setState(() {
        _searching = false;
        _error = 'Não consegui falar com o YouTube Music. Confira a internet e tente de novo.';
      });
    }
  }

  void _setQuery(String q) {
    _controller.text = q;
    _debounce?.cancel();
    setState(() => _query = q);
    _searchOnline(q);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final local = lib.search(_query);
    final hasQuery = _query.trim().isNotEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 30, 14, 24),
      children: [
        const PageBanner(
          title: 'Buscar',
          subtitle: 'no YouTube Music e nas suas músicas',
          critter: CritterKind.cat,
        ),
        const SizedBox(height: 14),
        Panel(
          radius: 24,
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            onSubmitted: (v) {
              _debounce?.cancel();
              _searchOnline(v);
            },
            textInputAction: TextInputAction.search,
            style: kStyle(16, weight: 700, color: p.text),
            decoration: InputDecoration(
              hintText: 'Músicas, artistas, climas…',
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              prefixIcon: Icon(Icons.search_rounded, color: p.ink),
              suffixIcon: !hasQuery
                  ? null
                  : IconButton(
                      tooltip: 'Limpar',
                      icon: Icon(Icons.close_rounded, color: p.ink),
                      onPressed: () => _setQuery(''),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (!hasQuery) ...[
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
          const EmptyBunny(
            title: 'O que vamos ouvir?',
            message: 'Busque na sua biblioteca e no YouTube Music,\nsem anúncios e sem precisar de conta.',
          ),
        ] else ...[
          if (local.isNotEmpty) ...[
            const SectionTitle('Na sua biblioteca'),
            const SizedBox(height: 8),
            for (final (i, s) in local.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: SongTile(
                  song: s,
                  onTap: () => player.playQueue(local, start: i),
                ),
              ),
            const SizedBox(height: 14),
          ],
          SectionTitle(
            'YouTube Music',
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
                _error!,
                style: kStyle(14, weight: 700, color: p.muted),
              ),
            )
          else if (!_searching && _online.isEmpty && local.isEmpty)
            EmptyBunny(
              title: 'Nadinha encontrado',
              message: 'Nada com "$_query". Tente outro nome?',
            )
          else
            for (final (i, s) in _online.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: SongTile(
                  song: s,
                  onTap: () => player.playQueue(_online, start: i),
                ),
              ),
        ],
      ],
    );
  }
}
