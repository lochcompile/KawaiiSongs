import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../models/song.dart';
import 'history_service.dart';
import 'library_service.dart';
import 'online_music.dart';

// ---------------------------------------------------------------------------
// Como o Descobrir funciona (em resumo):
//
// 1. Gosto: cada música que a pessoa conhece ganha um peso. Tocar várias
//    vezes, ouvir até o fim, curtir, pôr numa playlist e escolher numa busca
//    somam; pular logo no começo e "não curti" diminuem. O peso vai caindo
//    com o tempo, para o gosto de agora valer mais que o de meses atrás.
//    Somando os pesos por artista sai a lista de artistas favoritos; das
//    buscas saem palavras ("lofi", "sertanejo", "anime").
// 2. Sementes: sorteamos (com mais chance para as de peso maior) algumas
//    músicas, artistas e buscas favoritas. Sorteio, e não só "as 5 mais",
//    para cada atualização trazer coisas diferentes.
// 3. Candidatas: para cada semente pedimos ao YouTube as músicas parecidas
//    (vídeos relacionados) ou buscamos o artista/termo.
// 4. Nota: cada candidata soma pontos de cada semente onde apareceu (mais
//    pontos quanto mais no topo da lista ela estava e quanto mais forte a
//    semente). Aparecer em várias sementes dá bônus; artista favorito dá
//    bônus; artista dispensado e sugestão que já apareceu muito sem ser
//    tocada perdem pontos. Músicas que a pessoa já conhece ficam de fora.
// 5. Variedade: no máximo 2 por artista e 6 por semente no mix.
// ---------------------------------------------------------------------------

/// "Banda Fofa - Topic", "BANDA FOFA" e "Banda Fofa Official" viram a mesma chave.
String artistKey(String artist) =>
    cleanArtist(artist)
        .toLowerCase()
        .replaceAll(RegExp(r'\s+(official|oficial)$'), '')
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim();

/// Título sem enfeites, para achar a mesma música em vídeos diferentes.
String titleKey(String title) => title
    .toLowerCase()
    .replaceAll(RegExp(r'[\(\[][^\)\]]*[\)\]]'), ' ')
    .replaceAll(RegExp(r'\b(ft|feat)\.?\s.*$'), ' ')
    .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
    .trim();

String songKey(Song s) => '${artistKey(s.artist)}|${titleKey(s.title)}';

const _stopwords = {
  'the',
  'and',
  'with',
  'for',
  'you',
  'que',
  'com',
  'para',
  'uma',
  'das',
  'dos',
  'del',
  'los',
  'las',
  'música',
  'musica',
  'músicas',
  'musicas',
  'music',
  'song',
  'songs',
  'lyrics',
  'letra',
  'official',
  'oficial',
  'video',
  'vídeo',
  'audio',
  'áudio',
  'feat',
  'remix',
  'mix',
  'hits',
  'playlist',
  'full',
  'album',
  'ao',
  'vivo',
  'live',
  'cover',
  'versão',
};

/// Vídeos que não são música (para não aparecerem nas sugestões).
final _notMusic = RegExp(
  r'\b(react|reaction|reagindo|tutorial|how to|como fazer|podcast|entrevista|'
  r'interview|trailer|gameplay|unboxing|vlog|aula|lesson)\b',
  caseSensitive: false,
);

/// O gosto da pessoa, tirado do histórico e da biblioteca.
class TasteProfile {
  TasteProfile._();

  /// Peso de cada música conhecida (pode ser negativo).
  final Map<String, double> songWeights = {};
  final Map<String, Song> songs = {};

  /// Peso de cada artista (chave de [artistKey]) e o nome para mostrar.
  final Map<String, double> artists = {};
  final Map<String, String> artistNames = {};

  /// Palavras das buscas, com peso.
  final Map<String, double> terms = {};

  /// Buscas inteiras, com peso (viram sementes).
  final Map<String, double> queries = {};

  /// Tudo o que a pessoa já conhece (para não sugerir de novo).
  final Set<String> knownIds = {};
  final Set<String> knownKeys = {};

  bool get isEmpty =>
      songWeights.values.every((w) => w <= 0) && queries.isEmpty;

  List<(Song, double)> get topSongs {
    final list = [
      for (final e in songWeights.entries)
        if (e.value > 0) (songs[e.key]!, e.value),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  List<(String, double)> get topArtists {
    final list = [
      for (final e in artists.entries)
        if (e.value > 0 && e.key.isNotEmpty) (e.key, e.value),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    return list;
  }

  List<String> get topTerms {
    final list = terms.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return [for (final e in list.take(12)) e.key];
  }

  /// -1 (dispensado/pulado) a 1 (o artista favorito).
  double artistAffinity(String key) {
    final w = artists[key];
    if (w == null || w == 0) return 0;
    final top = topArtists.firstOrNull?.$2 ?? 1;
    return (w / top).clamp(-1.0, 1.0);
  }

  factory TasteProfile.build({
    required HistoryService history,
    required LibraryService library,
    DateTime? now,
  }) {
    final t = now ?? history.now();
    final p = TasteProfile._();
    double ageDays(DateTime d) => max(0, t.difference(d).inHours / 24);

    void add(Song s, double w) {
      p.songs[s.id] = s;
      p.songWeights.update(s.id, (v) => v + w, ifAbsent: () => w);
    }

    // Ouvidas: tocar várias vezes e ir até o fim somam; pular tira.
    for (final st in history.stats) {
      final recency = exp(-ageDays(st.last) / 45);
      final base =
          1.2 * log(1 + st.plays) +
          0.4 * min(st.completes, 10) -
          0.9 * st.skips;
      add(st.song, base * (0.35 + 0.65 * recency));
    }

    // Curtidas valem bastante; as mais recentes um pouco mais.
    for (final (i, s) in library.likedSongs.indexed) {
      add(s, 2.5 + (i < 50 ? 0.5 : 0));
    }
    for (final name in library.playlistNames) {
      for (final s in library.playlist(name)) {
        add(s, 0.6);
      }
    }
    for (final s in library.songs) {
      add(s, 0.3);
    }

    // Buscas: a busca em si (semente) e as palavras dela (gosto).
    for (final e in history.searches) {
      final w = e.count * exp(-ageDays(e.last) / 30) + 0.5 * e.picks.length;
      p.queries[e.query] = w;
      for (final word in e.query.toLowerCase().split(
        RegExp(r'[^\p{L}\p{N}-]+', unicode: true),
      )) {
        if (word.length < 3 || _stopwords.contains(word)) continue;
        p.terms.update(word, (v) => v + w, ifAbsent: () => w);
      }
      for (final id in e.picks) {
        final st = history.stats.where((s) => s.song.id == id).firstOrNull;
        if (st != null) add(st.song, 1.2);
      }
    }

    for (final e in p.songWeights.entries) {
      final s = p.songs[e.key]!;
      final key = artistKey(s.artist);
      if (s.artist == Song.unknownArtist || key.isEmpty) continue;
      p.artists.update(key, (v) => v + e.value, ifAbsent: () => e.value);
      p.artistNames.putIfAbsent(key, () => cleanArtist(s.artist));
    }
    history.dislikedArtists.forEach((key, n) {
      p.artists.update(key, (v) => v - 1.5 * n, ifAbsent: () => -1.5 * n);
    });

    p.knownIds.addAll(p.songs.keys);
    p.knownKeys.addAll(p.songs.values.map(songKey));
    return p;
  }
}

/// Uma sugestão e o porquê dela.
class Recommendation {
  const Recommendation(this.song, this.score, this.reason);
  final Song song;
  final double score;
  final Msg reason;
}

/// Uma prateleira: "Porque você ouviu X".
class Shelf {
  const Shelf(this.title, this.songs);
  final Msg title;
  final List<Song> songs;
}

class DiscoverResult {
  const DiscoverResult({
    required this.mix,
    required this.shelves,
    required this.at,
    required this.historyVersion,
  });
  final List<Recommendation> mix;
  final List<Shelf> shelves;
  final DateTime at;
  final int historyVersion;

  static Map<String, dynamic> _msg(Msg m) => {'k': m.key, 'a': m.args};
  static Msg _unmsg(dynamic j) => Msg(
    (j as Map)['k'] as String,
    (j['a'] as Map?)?.map((k, v) => MapEntry('$k', v)),
  );

  Map<String, dynamic> toJson() => {
    'at': at.millisecondsSinceEpoch,
    'v': historyVersion,
    'mix': [
      for (final r in mix)
        {'s': r.song.toJson(), 'n': r.score, 'r': _msg(r.reason)},
    ],
    'shelves': [
      for (final sh in shelves)
        {
          't': _msg(sh.title),
          's': [for (final s in sh.songs) s.toJson()],
        },
    ],
  };

  static DiscoverResult fromJson(Map<String, dynamic> j) => DiscoverResult(
    at: DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
    historyVersion: j['v'] as int? ?? 0,
    mix: [
      for (final r in j['mix'] as List)
        Recommendation(
          Song.fromJson((r as Map)['s'] as Map<String, dynamic>),
          (r['n'] as num).toDouble(),
          _unmsg(r['r']),
        ),
    ],
    shelves: [
      for (final sh in j['shelves'] as List)
        Shelf(_unmsg((sh as Map)['t']), [
          for (final s in sh['s'] as List)
            Song.fromJson(s as Map<String, dynamic>),
        ]),
    ],
  );
}

/// De onde veio a semente: uma música, um artista ou uma busca.
enum SeedKind { song, artist, query }

/// Ponto de partida para buscar parecidas.
class Seed {
  Seed(this.kind, this.id, this.weight, this.reason);
  final SeedKind kind;
  final String id;
  final double weight;
  final Msg reason;
  List<Song> results = const [];
}

class _Cand {
  _Cand(this.song);
  Song song;
  double score = 0;
  double best = 0;
  Seed? bestSeed;
  final Set<Seed> seeds = {};
}

/// Monta as sugestões: o "algoritmo" do Descobrir.
class Recommender {
  Recommender(this.profile, {required this.history, Random? random})
    : _random = random ?? Random();

  final TasteProfile profile;
  final HistoryService history;
  final Random _random;

  static const songSeeds = 5;
  static const artistSeeds = 2;
  static const querySeeds = 2;
  static const mixSize = 30;

  /// Sorteia [n] itens, com mais chance para os de peso maior.
  List<T> _sample<T>(List<(T, double)> items, int n) {
    final pool = [...items.where((e) => e.$2 > 0)];
    final out = <T>[];
    while (out.length < n && pool.isNotEmpty) {
      final total = pool.fold<double>(0, (a, e) => a + e.$2);
      var r = _random.nextDouble() * total;
      var i = 0;
      for (; i < pool.length - 1; i++) {
        r -= pool[i].$2;
        if (r <= 0) break;
      }
      out.add(pool.removeAt(i).$1);
    }
    return out;
  }

  List<Seed> pickSeeds() {
    final seeds = <Seed>[];
    final songs = [
      for (final (s, w) in profile.topSongs.take(15))
        if (s.isOnline) (s, w),
    ];
    for (final s in _sample(songs, songSeeds)) {
      seeds.add(
        Seed(
          SeedKind.song,
          s.path.substring(Song.onlinePrefix.length),
          profile.songWeights[s.id]!,
          Msg('Porque você ouviu "{title}"', {'title': s.title}),
        ),
      );
    }
    for (final a in _sample(profile.topArtists.take(8).toList(), artistSeeds)) {
      final name = profile.artistNames[a] ?? a;
      seeds.add(
        Seed(
          SeedKind.artist,
          name,
          profile.artists[a]!,
          Msg('Porque você curte {artist}', {'artist': name}),
        ),
      );
    }
    final queries = [for (final e in profile.queries.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
    for (final q in _sample(queries.take(10).toList(), querySeeds)) {
      seeds.add(
        Seed(
          SeedKind.query,
          q,
          profile.queries[q]!,
          Msg('Parecida com a sua busca "{q}"', {'q': q}),
        ),
      );
    }
    return seeds;
  }

  bool _excluded(Song s) =>
      profile.knownIds.contains(s.id) ||
      profile.knownKeys.contains(songKey(s)) ||
      history.dismissed.contains(s.id) ||
      _notMusic.hasMatch(s.title);

  /// Junta as respostas das sementes e dá nota para cada candidata.
  List<Recommendation> rank(List<Seed> seeds) {
    final byKey = <String, _Cand>{};
    final maxW = seeds.fold<double>(0, (a, s) => max(a, s.weight));
    for (final seed in seeds) {
      final kindW = switch (seed.kind) {
        SeedKind.song => 1.0,
        SeedKind.artist => 0.75,
        SeedKind.query => 0.6,
      };
      final norm = maxW > 0 ? (seed.weight / maxW).clamp(0.4, 1.0) : 1.0;
      for (final (i, s) in seed.results.indexed) {
        if (_excluded(s)) continue;
        final c = byKey.putIfAbsent(songKey(s), () => _Cand(s));
        final contrib = kindW * norm / (1 + 0.12 * i);
        c.score += contrib;
        c.seeds.add(seed);
        if (contrib > c.best) {
          c.best = contrib;
          c.bestSeed = seed;
        }
      }
    }

    final terms = profile.topTerms;
    final recs = <(Recommendation, Seed?)>[];
    for (final c in byKey.values) {
      var score = c.score * (1 + 0.35 * (c.seeds.length - 1));
      final aKey = artistKey(c.song.artist);
      final aff = profile.artistAffinity(aKey);
      score += aff > 0 ? 0.5 * aff : 0.8 * aff;
      final text = '${titleKey(c.song.title)} $aKey';
      final hits = terms.where(text.contains).length;
      score += 0.15 * min(hits, 2);
      score -= 0.12 * history.timesShown(c.song);
      score -= 0.6 * (history.dislikedArtists[aKey] ?? 0);

      var reason = c.bestSeed!.reason;
      if (aff >= 0.3 && c.bestSeed!.kind != SeedKind.song) {
        reason = Msg('Porque você curte {artist}', {
          'artist': profile.artistNames[aKey] ?? cleanArtist(c.song.artist),
        });
      } else if (c.seeds.length >= 3) {
        reason = const Msg('Combina com várias que você ouve');
      }
      recs.add((Recommendation(c.song, score, reason), c.bestSeed));
    }
    recs.sort((a, b) => b.$1.score.compareTo(a.$1.score));

    // Variedade: no máximo 2 por artista e 6 por semente.
    final perArtist = <String, int>{};
    final perSeed = <Seed?, int>{};
    final out = <Recommendation>[];
    for (final (r, seed) in recs) {
      final a = artistKey(r.song.artist);
      if ((perArtist[a] ?? 0) >= 2 || (perSeed[seed] ?? 0) >= 6) continue;
      perArtist[a] = (perArtist[a] ?? 0) + 1;
      perSeed[seed] = (perSeed[seed] ?? 0) + 1;
      out.add(r);
      if (out.length >= mixSize) break;
    }
    return out;
  }

  /// "Porque você ouviu X": as parecidas de cada música-semente, sem
  /// repetir o começo do mix.
  List<Shelf> shelves(List<Seed> seeds, List<Recommendation> mix) {
    final inMix = {for (final r in mix.take(12)) r.song.id};
    final out = <Shelf>[];
    for (final seed in seeds.where((s) => s.kind == SeedKind.song)) {
      final songs = <Song>[];
      final seen = <String>{};
      for (final s in seed.results) {
        if (_excluded(s) || inMix.contains(s.id)) continue;
        if (!seen.add(songKey(s))) continue;
        songs.add(s);
        if (songs.length >= 10) break;
      }
      if (songs.length >= 3) out.add(Shelf(seed.reason, songs));
      if (out.length >= 2) break;
    }
    return out;
  }
}

enum DiscoverState { idle, loading, ready, error }

/// O Descobrir: guarda as sugestões, sabe quando atualizar e busca as
/// candidatas no YouTube.
class DiscoverService extends ChangeNotifier {
  DiscoverService(
    this._prefs, {
    required this.history,
    required this.library,
    required this.online,
    this.random,
  }) {
    _load();
  }

  static const _kCache = 'discover.cache';

  /// Recalcula sozinho depois desse tempo ou de tantas músicas novas.
  static const staleAfter = Duration(hours: 6);
  static const staleAfterPlays = 8;

  final SharedPreferences _prefs;
  final HistoryService history;
  final LibraryService library;
  final OnlineMusic? online;

  /// Sorteio das sementes (fixo nos testes).
  final Random? random;

  DiscoverState _state = DiscoverState.idle;
  DiscoverResult? _result;
  Msg? _error;

  DiscoverState get state => _state;
  DiscoverResult? get result => _result;
  Msg? get error => _error;
  bool get loading => _state == DiscoverState.loading;

  /// O gosto calculado agora (para mostrar "Seu gosto").
  TasteProfile get profile =>
      TasteProfile.build(history: history, library: library);

  bool get needsRefresh {
    final r = _result;
    if (r == null) return true;
    if (history.now().difference(r.at) > staleAfter) return true;
    return history.version - r.historyVersion >= staleAfterPlays;
  }

  /// Ao abrir a aba: só busca se estiver velho.
  Future<void> maybeRefresh() async {
    if (needsRefresh) await refresh();
  }

  Future<void> refresh() async {
    if (loading) return;
    final source = online;
    final taste = profile;
    if (taste.isEmpty) {
      _result = null;
      _state = DiscoverState.ready;
      notifyListeners();
      return;
    }
    if (source == null) return;

    _state = DiscoverState.loading;
    _error = null;
    notifyListeners();

    final r = Recommender(taste, history: history, random: random);
    final seeds = r.pickSeeds();
    var failures = 0;
    await Future.wait([
      for (final seed in seeds)
        () async {
          try {
            seed.results = switch (seed.kind) {
              SeedKind.song => await source.related(seed.id),
              _ => await source.search(seed.id),
            };
          } catch (e) {
            failures++;
            debugPrint('KawaiiSongs: semente "${seed.id}" falhou: $e');
          }
        }(),
    ]);

    if (seeds.isNotEmpty && failures == seeds.length) {
      _state = DiscoverState.error;
      _error = const Msg(
        'Não consegui falar com o YouTube Music. Confira a internet e tente de novo.',
      );
      notifyListeners();
      return;
    }

    final mix = r.rank(seeds);
    _result = DiscoverResult(
      mix: mix,
      shelves: r.shelves(seeds, mix),
      at: history.now(),
      historyVersion: history.version,
    );
    history.markShown(mix.take(15).map((e) => e.song));
    _state = DiscoverState.ready;
    _save();
    notifyListeners();
  }

  /// "Não curti": some agora e o algoritmo aprende.
  void dismiss(Song s) {
    history.dismiss(s, artistKey(s.artist));
    final r = _result;
    if (r == null) return;
    _result = DiscoverResult(
      mix: [
        for (final e in r.mix)
          if (e.song != s) e,
      ],
      shelves: [
        for (final sh in r.shelves)
          Shelf(sh.title, [
            for (final x in sh.songs)
              if (x != s) x,
          ]),
      ],
      at: r.at,
      historyVersion: history.version,
    );
    _save();
    notifyListeners();
  }

  void _save() {
    final r = _result;
    if (r == null) {
      _prefs.remove(_kCache);
    } else {
      _prefs.setString(_kCache, jsonEncode(r.toJson()));
    }
  }

  void _load() {
    final raw = _prefs.getString(_kCache);
    if (raw == null) return;
    try {
      _result = DiscoverResult.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      _state = DiscoverState.ready;
    } catch (e) {
      debugPrint('KawaiiSongs: sugestões guardadas estragadas ($e)');
    }
  }
}
