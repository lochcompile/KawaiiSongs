import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import '../services/discover_service.dart';
import '../services/history_service.dart';
import '../services/player_service.dart';
import '../theme/kawaii_theme.dart';
import '../widgets/art.dart';
import '../widgets/common.dart';
import '../widgets/doodle.dart';

/// Descobrir: sugestões com a cara da pessoa (o algoritmo fica em
/// discover_service.dart), o gosto dela, o que ouviu e o que pesquisou.
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key, required this.onSearch});

  /// Abre a busca com um termo (as buscas recentes).
  final ValueChanged<String> onSearch;

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<DiscoverService>().maybeRefresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final discover = context.watch<DiscoverService>();
    final history = context.watch<HistoryService>();
    final player = context.read<PlayerService>();
    final taste = discover.profile;
    final result = discover.result;
    final mix = result?.mix ?? const <Recommendation>[];

    return ListView(
      padding: EdgeInsets.fromLTRB(14, 30, 14, bottomGap(context)),
      children: [
        PageBanner(
          title: context.tr('Descobrir'),
          subtitle: context.tr('músicas com a sua cara'),
          critter: CritterKind.panda,
          actions: [
            InkIconButton(
              icon: Icons.refresh_rounded,
              label: context.tr('Novas sugestões'),
              onPressed: discover.loading || taste.isEmpty
                  ? null
                  : discover.refresh,
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (taste.isEmpty)
          const _Learning()
        else ...[
          _TasteCard(taste: taste, onSearch: widget.onSearch),
          const SizedBox(height: 20),
          SectionTitle(
            context.tr('Feito pra você'),
            trailing: discover.loading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: p.ink,
                    ),
                  )
                : mix.isEmpty
                ? null
                : SectionLink(
                    context.tr('Tocar mix'),
                    onTap: () =>
                        player.playQueue([for (final r in mix) r.song]),
                  ),
          ),
          const SizedBox(height: 8),
          if (mix.isEmpty)
            _Note(
              loading: discover.loading,
              text: discover.loading
                  ? context.tr('Procurando músicas com a sua cara…')
                  : discover.error?.of(context) ??
                        context.tr(
                          'Ainda não achei sugestões. Ouça mais umas músicas e toque em atualizar.',
                        ),
              action: discover.state == DiscoverState.error
                  ? context.tr('Tentar de novo')
                  : null,
              onAction: discover.refresh,
            )
          else
            for (final (i, r) in mix.take(20).indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: SongTile(
                  song: r.song,
                  note: r.reason.of(context),
                  onTap: () =>
                      player.playQueue([for (final r in mix) r.song], start: i),
                  onDismiss: () {
                    discover.dismiss(r.song);
                    showCuteSnack(
                      context,
                      context.tr('Entendido! Vou sugerir menos assim.'),
                    );
                  },
                ),
              ),
          for (final shelf in result?.shelves ?? const <Shelf>[]) ...[
            const SizedBox(height: 14),
            SectionTitle(shelf.title.of(context)),
            _ShelfRow(songs: shelf.songs),
          ],
        ],
        if (history.recent.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionTitle(context.tr('Ouvidas recentemente')),
          const SizedBox(height: 8),
          for (final (i, st) in history.recent.take(8).indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: SongTile(
                song: st.song,
                note: st.plays == 1
                    ? context.tr('tocou 1 vez')
                    : context.tr('tocou {n} vezes', {'n': st.plays}),
                onTap: () => player.playQueue([
                  for (final s in history.recent.take(8)) s.song,
                ], start: i),
              ),
            ),
        ],
        if (history.searches.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionTitle(context.tr('Suas buscas')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in history.searches.take(14))
                KawaiiChip(
                  label: e.query,
                  icon: Icons.history_rounded,
                  selected: false,
                  onTap: () => widget.onSearch(e.query),
                ),
            ],
          ),
        ],
        if (!history.isEmpty) ...[
          const SizedBox(height: 22),
          Center(
            child: Text(
              context.tr('O histórico e o seu gosto ficam só neste aparelho.'),
              textAlign: TextAlign.center,
              style: kStyle(12.5, weight: 700, color: p.muted),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => _confirmClear(context),
              child: Text(
                context.tr('Apagar histórico'),
                style: kStyle(13, weight: 900, color: p.ink),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.tr('Apagar histórico?')),
        content: Text(
          context.tr(
            'O Descobrir esquece o que você ouviu e pesquisou. Curtidas e playlists continuam.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.tr('Cancelar')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.tr('Apagar')),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<HistoryService>().clear();
      await context.read<DiscoverService>().refresh();
    }
  }
}

/// Antes de ter histórico: explica como o Descobrir aprende.
class _Learning extends StatelessWidget {
  const _Learning();

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return WindowPanel(
      title: context.tr('aprendendo seu gosto'),
      icon: Doodle.spark,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const PeekingCritters([
              CritterKind.panda,
              CritterKind.bunny,
              CritterKind.cat,
            ], size: 46),
            const SizedBox(height: 12),
            Text(
              context.tr('Ainda não sei do que você gosta!'),
              textAlign: TextAlign.center,
              style: kStyle(17, weight: 600, display: true, color: p.text),
            ),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'Ouça, curta e pesquise algumas músicas. Eu presto atenção no '
                'que você repete, no que pula e no que procura, e monto '
                'sugestões com a sua cara aqui.',
              ),
              textAlign: TextAlign.center,
              style: kStyle(13.5, weight: 700, color: p.muted),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Seu gosto": artistas e palavras que mais aparecem.
class _TasteCard extends StatelessWidget {
  const _TasteCard({required this.taste, required this.onSearch});
  final TasteProfile taste;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final artists = taste.topArtists.take(6).toList();
    final terms = taste.topTerms.take(5).toList();
    return WindowPanel(
      title: context.tr('seu gosto'),
      icon: Doodle.heart,
      buttons: const [WinGlyph.minimize, WinGlyph.close],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (artists.isNotEmpty) ...[
              Text(
                context.tr('Artistas que você mais ouve'),
                style: kStyle(12.5, weight: 900, color: p.muted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final (i, (key, _)) in artists.indexed)
                    KawaiiChip(
                      label: taste.artistNames[key] ?? key,
                      icon: i == 0 ? Icons.favorite_rounded : null,
                      selected: i == 0,
                      onTap: () => onSearch(taste.artistNames[key] ?? key),
                    ),
                ],
              ),
            ],
            if (terms.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                context.tr('Você procura muito'),
                style: kStyle(12.5, weight: 900, color: p.muted),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  for (final t in terms)
                    KawaiiChip(
                      label: t,
                      icon: Icons.search_rounded,
                      selected: false,
                      onTap: () => onSearch(t),
                    ),
                ],
              ),
            ],
            if (artists.isEmpty && terms.isEmpty)
              Text(
                context.tr('Continue ouvindo que eu vou aprendendo ♡'),
                style: kStyle(13.5, weight: 700, color: p.muted),
              ),
          ],
        ),
      ),
    );
  }
}

/// Prateleira deitada com polaroides.
class _ShelfRow extends StatelessWidget {
  const _ShelfRow({required this.songs});
  final List<Song> songs;

  @override
  Widget build(BuildContext context) {
    final player = context.read<PlayerService>();
    return SizedBox(
      height: 172,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        itemCount: songs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final s = songs[i];
          return Semantics(
            button: true,
            label: '${s.title}, ${s.artistIn(context)}',
            excludeSemantics: true,
            child: Polaroid(
              width: 112,
              photoHeight: 84,
              angle: i.isEven ? -0.035 : 0.03,
              caption: s.title,
              onTap: () => player.playQueue(songs, start: i),
              photo: SongCover.forSong(s, size: 112, radius: 0, border: false),
            ),
          );
        },
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({
    required this.text,
    this.loading = false,
    this.action,
    this.onAction,
  });
  final String text;
  final bool loading;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Critter(CritterKind.panda, size: 42, bounce: loading),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text, style: kStyle(13.5, weight: 800, color: p.text)),
          ),
          if (action != null)
            PillButton(
              icon: Icons.refresh_rounded,
              label: action!,
              filled: false,
              onPressed: onAction,
            ),
        ],
      ),
    );
  }
}
