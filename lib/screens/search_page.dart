import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/library_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/common.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final player = context.read<PlayerService>();
    final results = lib.search(_query);
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
      children: [
        Text('Buscar', style: kStyle(28, weight: 600, display: true, color: p.text)),
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          onChanged: (v) => setState(() => _query = v),
          style: kStyle(15, weight: 700, color: p.text),
          decoration: InputDecoration(
            hintText: 'Músicas ou artistas…',
            prefixIcon: Icon(Icons.search_rounded, color: p.muted),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar',
                    icon: Icon(Icons.close_rounded, color: p.muted),
                    onPressed: () => setState(() {
                      _controller.clear();
                      _query = '';
                    }),
                  ),
          ),
        ),
        const SizedBox(height: 16),
        if (_query.trim().isEmpty)
          const EmptyBunny(title: 'O que vamos ouvir?', message: 'Digite o nome de uma música ou de um artista.')
        else if (results.isEmpty)
          EmptyBunny(title: 'Nadinha encontrado', message: 'Nenhuma música com "$_query" na sua biblioteca.')
        else
          for (final (i, s) in results.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: SongTile(
                song: s,
                onTap: () => player.playQueue(results, start: i),
              ),
            ),
      ],
    );
  }
}
