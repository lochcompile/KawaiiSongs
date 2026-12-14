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
import '../widgets/music_widgets.dart';
import '../widgets/player_widgets.dart';

/// A página do artista, do jeito do Spotify (só que fofa): as mais ouvidas,
/// as que você curtiu, seguir e a discografia por tipo.
class ArtistScreen extends StatefulWidget {
  const ArtistScreen({super.key, required this.item});

  /// O artista. Sem endereço (aberto pelo nome no player), o Spotify acha.
  final MusicItem item;

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  ArtistPage? _page;
  bool _failed = false;
  bool _allPopular = false;
  bool _showLiked = false;
  ReleaseGroup? _group;
  final Map<ReleaseGroup, List<Release>> _releases = {};
  final Map<ReleaseGroup, bool> _more = {};
  bool _loadingMore = false;

  static const _tabs = [
    ReleaseGroup.album,
    ReleaseGroup.single,
    ReleaseGroup.compilation,
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final online = context.read<OnlineMusic?>();
    final item = widget.item;
    if (online == null) {
      setState(() => _failed = true);
      return;
    }
    setState(() => _failed = false);
    try {
      final uri = item.browseId ?? await online.findArtist(item.title);
      if (uri == null) throw StateError('não achei "${item.title}"');
      final page = await online.artist(uri);
      if (!mounted) return;
      setState(() {
        _page = page;
        _releases
          ..clear()
          ..addAll({
            for (final e in page.releases.entries) e.key: [...e.value],
          });
        _more
          ..clear()
          ..addAll(page.hasMore);
        _group = _tabs.where(_releases.containsKey).firstOrNull;
      });
    } catch (e) {
      appLog.add('Spotify', 'não abriu o artista ${item.title}: $e');
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _loadMore(ReleaseGroup g) async {
    final page = _page;
    final online = context.read<OnlineMusic?>();
    if (page == null || online == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final have = _releases[g] ?? const [];
      final (more, hasMore) = await online.releases(
        page.uri,
        g,
        offset: have.length,
      );
      final titles = {for (final r in have) r.item.title.toLowerCase()};
      if (!mounted) return;
      setState(() {
        _releases[g] = [
          ...have,
          for (final r in more)
            if (titles.add(r.item.title.toLowerCase())) r,
        ];
        _more[g] = hasMore && more.isNotEmpty;
      });
    } catch (e) {
      appLog.add('Spotify', 'mais lançamentos: $e');
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _play(List<Song> songs, int i, {bool shuffle = false}) {
    if (songs.isEmpty) return;
    final player = context.read<PlayerService>();
    if (shuffle != player.shuffle) player.toggleShuffle();
    player.playQueue(songs, start: i);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final page = _page;
    return KawaiiBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          foregroundColor: p.ink,
        ),
        body: Column(
          children: [
            Expanded(
              child: page == null
                  ? Center(
                      child: _failed
                          ? EmptyBunny(
                              title: context.tr('Ops!'),
                              message: context.tr(
                                'Não consegui abrir agora. Confira a internet e tente de novo.',
                              ),
                              action: PillButton(
                                icon: Icons.refresh_rounded,
                                label: context.tr('Tentar de novo'),
                                onPressed: _load,
                              ),
                            )
                          : Critter(CritterKind.cat, size: 70, bounce: true),
                    )
                  : _body(context, page),
            ),
            const MiniPlayer(),
          ],
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ArtistPage page) {
    final lib = context.watch<LibraryService>();
    final liked = lib.likedBy(page.name);
    final popular = page.popular.take(_allPopular ? 10 : 5).toList();
    final appears = _releases[ReleaseGroup.appearsOn] ?? const <Release>[];
    final tabs = _tabs.where(_releases.containsKey).toList();
    final group = _group;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomGap(context)),
      children: [
        _Hero(page: page),
        const SizedBox(height: 16),
        _Actions(
          page: page,
          onPlay: () => _play(page.popular, 0),
          onShuffle: () => _play(page.popular, 0, shuffle: true),
        ),
        if (liked.isNotEmpty) ...[
          const SizedBox(height: 18),
          _LikedCard(
            page: page,
            count: liked.length,
            open: _showLiked,
            onTap: () => setState(() => _showLiked = !_showLiked),
          ),
          if (_showLiked)
            for (final (i, s) in liked.indexed)
              Padding(
                padding: const EdgeInsets.only(top: 9),
                child: SongTile(song: s, onTap: () => _play(liked, i)),
              ),
        ],
        if (popular.isNotEmpty) ...[
          const SizedBox(height: 22),
          SectionTitle(
            context.tr('Populares'),
            trailing: page.popular.length > 5
                ? SectionLink(
                    _allPopular
                        ? context.tr('Ver menos')
                        : context.tr('Ver mais'),
                    onTap: () => setState(() => _allPopular = !_allPopular),
                  )
                : null,
          ),
          const SizedBox(height: 6),
          for (final (i, s) in popular.indexed)
            _PopularRow(
              rank: i + 1,
              song: s,
              popularity: page.popularity[s.videoId],
              onTap: () => _play(page.popular, i),
            ),
        ],
        if (tabs.isNotEmpty && group != null) ...[
          const SizedBox(height: 22),
          SectionTitle(context.tr('Discografia')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 8,
            children: [
              for (final g in tabs)
                KawaiiChip(
                  label: _groupLabel(context, g),
                  selected: g == group,
                  onTap: () => setState(() => _group = g),
                ),
            ],
          ),
          _ReleaseRow(
            releases: _releases[group]!,
            more: _more[group] == true,
            loading: _loadingMore,
            onMore: () => _loadMore(group),
          ),
        ],
        if (appears.isNotEmpty) ...[
          const SizedBox(height: 14),
          SectionTitle(context.tr('Aparece em')),
          _ReleaseRow(
            releases: appears,
            more: _more[ReleaseGroup.appearsOn] == true,
            loading: _loadingMore,
            onMore: () => _loadMore(ReleaseGroup.appearsOn),
          ),
        ],
        if (page.popular.isEmpty && _releases.isEmpty)
          EmptyBunny(
            title: context.tr('Nada por aqui'),
            message: context.tr('O Spotify não mostrou músicas nesta página.'),
          ),
      ],
    );
  }
}

String _groupLabel(BuildContext context, ReleaseGroup g) => switch (g) {
  ReleaseGroup.album => context.tr('Álbuns'),
  ReleaseGroup.single => context.tr('Singles e EPs'),
  ReleaseGroup.compilation => context.tr('Coletâneas'),
  ReleaseGroup.appearsOn => context.tr('Aparece em'),
};

/// Foto redondinha com fita, nome, seguidores e estilos.
class _Hero extends StatelessWidget {
  const _Hero({required this.page});
  final ArtistPage page;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final followers = page.followers;
    return Column(
      children: [
        Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: p.paper,
                border: Border.all(color: p.ink, width: 3),
                boxShadow: inkShadow(p, x: 3, y: 5),
              ),
              padding: const EdgeInsets.all(6),
              child: ClipOval(
                child: MusicCover(item: page.item, size: 170, border: false),
              ),
            ),
            const Positioned(top: -8, child: Tape(angle: -0.12, width: 64)),
            Positioned(
              right: -6,
              bottom: 4,
              child: Critter(CritterKind.bunny, size: 46, bounce: true),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          page.name,
          textAlign: TextAlign.center,
          style: kStyle(30, weight: 600, display: true, color: p.text),
        ),
        if (followers != null) ...[
          const SizedBox(height: 2),
          Text(
            context.tr('{n} seguidores', {
              'n': compactNumber(followers, context.lang),
            }),
            style: kStyle(13.5, weight: 800, color: p.muted),
          ),
        ],
        if (page.genres.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final g in page.genres.take(3))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: p.soft,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.ink, width: 1.5),
                  ),
                  child: Text(g, style: kStyle(12, weight: 800, color: p.text)),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// Tocar, misturar e seguir.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.page,
    required this.onPlay,
    required this.onShuffle,
  });
  final ArtistPage page;
  final VoidCallback onPlay;
  final VoidCallback onShuffle;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final following = lib.isFollowing(page.uri);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        PillButton(
          icon: following
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          label: following ? context.tr('Seguindo') : context.tr('Seguir'),
          filled: following,
          onPressed: () {
            lib.toggleFollow(page.item);
            if (!following) {
              showCuteSnack(
                context,
                context.tr('Seguindo {name}! Fica na Biblioteca.', {
                  'name': page.name,
                }),
              );
            }
          },
        ),
        if (page.popular.isNotEmpty) ...[
          RoundIconButton(
            icon: Icons.shuffle_rounded,
            label: context.tr('Misturar'),
            onPressed: onShuffle,
            size: 50,
            iconSize: 26,
            color: p.ink,
          ),
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: p.ink, width: 2.5),
              boxShadow: inkShadow(p, x: 2, y: 3),
            ),
            child: RoundIconButton(
              icon: Icons.play_arrow_rounded,
              label: context.tr('Tocar'),
              onPressed: onPlay,
              size: 62,
              iconSize: 38,
              background: p.accent,
              color: p.onAccent,
            ),
          ),
        ],
      ],
    );
  }
}

/// "Músicas que você curtiu": como no Spotify, um cartão com a foto e um
/// coração.
class _LikedCard extends StatelessWidget {
  const _LikedCard({
    required this.page,
    required this.count,
    required this.open,
    required this.onTap,
  });
  final ArtistPage page;
  final int count;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return Panel(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  MusicCover(item: page.item, size: 52),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        color: p.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.ink, width: 2),
                      ),
                      child: Icon(
                        Icons.favorite_rounded,
                        size: 13,
                        color: p.onAccent,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('Músicas que você curtiu'),
                      style: kStyle(15, weight: 900, color: p.text),
                    ),
                    Text(
                      context.tr('{songs} de {name}', {
                        'songs': context.songs(count),
                        'name': page.name,
                      }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kStyle(12.5, weight: 700, color: p.muted),
                    ),
                  ],
                ),
              ),
              Icon(
                open
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: p.ink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Uma das mais ouvidas: posição, capinha, nome e o quanto é popular.
class _PopularRow extends StatelessWidget {
  const _PopularRow({
    required this.rank,
    required this.song,
    required this.popularity,
    required this.onTap,
  });
  final int rank;
  final Song song;
  final int? popularity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final lib = context.watch<LibraryService>();
    final playing = context.select<PlayerService, bool>(
      (pl) => pl.current == song,
    );
    final pop = popularity;
    return Semantics(
      button: true,
      label: '$rank. ${song.title}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: playing
                    ? Icon(Icons.graphic_eq_rounded, color: p.accent)
                    : Text(
                        '$rank',
                        textAlign: TextAlign.center,
                        style: kStyle(
                          19,
                          weight: 600,
                          display: true,
                          color: p.ink,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              SongCover.forSong(song, size: 48),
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
                        weight: 900,
                        color: playing ? p.accent : p.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (pop != null)
                      PopularityHearts(popularity: pop)
                    else if (song.duration != null)
                      Text(
                        formatDuration(song.duration!),
                        style: kStyle(12, weight: 700, color: p.muted),
                      ),
                  ],
                ),
              ),
              if (lib.isLiked(song))
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Icon(
                    Icons.favorite_rounded,
                    size: 20,
                    color: p.accent,
                    semanticLabel: context.tr('Curtida'),
                  ),
                ),
              SongMenuButton(song: song),
            ],
          ),
        ),
      ),
    );
  }
}

/// Popularidade (0 a 100) em 5 coraçõezinhos.
class PopularityHearts extends StatelessWidget {
  const PopularityHearts({super.key, required this.popularity});
  final int popularity;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    final full = ((popularity + 10) / 20).floor().clamp(1, 5);
    return Tooltip(
      message: context.tr('Popularidade: {n} de 100', {'n': popularity}),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Icon(
              i < full ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              size: 11,
              color: i < full ? p.accent : p.muted.withValues(alpha: 0.5),
            ),
        ],
      ),
    );
  }
}

/// Uma prateleira de lançamentos (polaroides com ano e tipo).
class _ReleaseRow extends StatelessWidget {
  const _ReleaseRow({
    required this.releases,
    required this.more,
    required this.loading,
    required this.onMore,
  });
  final List<Release> releases;
  final bool more;
  final bool loading;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final p = context.kp;
    return SizedBox(
      height: 214,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        itemCount: releases.length + (more ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          if (i == releases.length) {
            return Center(
              child: loading
                  ? Critter(CritterKind.chick, size: 44, bounce: true)
                  : PillButton(
                      icon: Icons.add_rounded,
                      label: context.tr('Ver mais'),
                      filled: false,
                      onPressed: onMore,
                    ),
            );
          }
          final r = releases[i];
          final type = r.isEp ? 'EP' : _releaseType(context, r.group);
          return Semantics(
            button: true,
            label: '${r.item.title}, ${r.year ?? ''} $type',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Polaroid(
                  width: 128,
                  photoHeight: 104,
                  angle: i.isEven ? -0.03 : 0.03,
                  caption: r.item.title,
                  onTap: () => openMusicItem(context, r.item),
                  photo: MusicCover(
                    item: r.item,
                    size: 128,
                    radius: 0,
                    border: false,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [?r.year, type].join(' • '),
                  style: kStyle(12, weight: 800, color: p.muted),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

String _releaseType(BuildContext context, ReleaseGroup g) => switch (g) {
  ReleaseGroup.album || ReleaseGroup.appearsOn => context.tr('Álbum'),
  ReleaseGroup.single => context.tr('Single'),
  ReleaseGroup.compilation => context.tr('Coletânea'),
};

/// Número curtinho, como no Spotify: "1,2 mil" / "1.2K" / "1.2万".
String compactNumber(int n, String lang) {
  String fmt(double v, String sep) {
    final s = v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    final t = s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
    return t.replaceAll('.', sep);
  }

  // Japonês, chinês e coreano contam de 10 mil em 10 mil.
  final east = switch (lang) {
    'ja' => ('万', '億'),
    'zh' => ('万', '亿'),
    'yue' => ('萬', '億'),
    'ko' => ('만', '억'),
    _ => null,
  };
  if (east != null) {
    if (n >= 100000000) return '${fmt(n / 100000000, '.')}${east.$2}';
    if (n >= 10000) return '${fmt(n / 10000, '.')}${east.$1}';
    return '$n';
  }
  if (lang == 'pt' || lang == 'yrl') {
    if (n >= 1000000) return '${fmt(n / 1000000, ',')} mi';
    if (n >= 1000) return '${fmt(n / 1000, ',')} mil';
    return '$n';
  }
  // Os outros: 1.2M / 1,2 M, com a vírgula ou o ponto de cada idioma.
  const dot = {'en', 'sco', 'ga', 'he', 'yi', 'ar', 'tok', 'la'};
  final sep = dot.contains(lang) ? '.' : ',';
  final gap = dot.contains(lang) ? '' : '\u00a0';
  if (n >= 1000000) return '${fmt(n / 1000000, sep)}${gap}M';
  if (n >= 1000) return '${fmt(n / 1000, sep)}${gap}K';
  return '$n';
}
