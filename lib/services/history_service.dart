import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/song.dart';

/// Quanto uma música foi ouvida.
class PlayStat {
  PlayStat(this.song, {required this.first, required this.last});

  Song song;
  int plays = 0;

  /// Ouvida até o fim (ou quase).
  int completes = 0;

  /// Pulada logo no começo.
  int skips = 0;
  DateTime first;
  DateTime last;

  Map<String, dynamic> toJson() => {
    'song': song.toJson(),
    'p': plays,
    'c': completes,
    's': skips,
    'f': first.millisecondsSinceEpoch,
    'l': last.millisecondsSinceEpoch,
  };

  static PlayStat fromJson(Map<String, dynamic> j) =>
      PlayStat(
          Song.fromJson(j['song'] as Map<String, dynamic>),
          first: DateTime.fromMillisecondsSinceEpoch(j['f'] as int),
          last: DateTime.fromMillisecondsSinceEpoch(j['l'] as int),
        )
        ..plays = j['p'] as int? ?? 0
        ..completes = j['c'] as int? ?? 0
        ..skips = j['s'] as int? ?? 0;
}

/// Uma busca feita, e o que foi tocado a partir dela.
class SearchEntry {
  SearchEntry(this.query, this.last);
  final String query;
  DateTime last;
  int count = 1;
  final List<String> picks = [];

  Map<String, dynamic> toJson() => {
    'q': query,
    'l': last.millisecondsSinceEpoch,
    'n': count,
    'p': picks,
  };

  static SearchEntry fromJson(Map<String, dynamic> j) =>
      SearchEntry(
          j['q'] as String,
          DateTime.fromMillisecondsSinceEpoch(j['l'] as int),
        )
        ..count = j['n'] as int? ?? 1
        ..picks.addAll([for (final p in j['p'] as List? ?? const []) '$p']);
}

/// Memória do que foi ouvido e pesquisado, guardada só no aparelho.
/// É daqui que o Descobrir aprende o gosto da pessoa.
class HistoryService extends ChangeNotifier {
  HistoryService(this._prefs, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now {
    _load();
  }

  static const _kKey = 'history.v1';
  static const maxSongs = 500;
  static const maxSearches = 60;

  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Map<String, PlayStat> _plays = {};
  final List<SearchEntry> _searches = [];
  final Set<String> _dismissed = {};

  /// Artistas que a pessoa dispensou nas sugestões (e quantas vezes).
  final Map<String, int> _dislikedArtists = {};

  /// Quantas vezes cada sugestão já apareceu sem ser tocada.
  final Map<String, int> _shown = {};

  /// Muda toda vez que algo novo entra (o Descobrir usa para saber se
  /// vale recalcular).
  int _version = 0;
  int get version => _version;

  DateTime now() => _now();

  Iterable<PlayStat> get stats => _plays.values;
  PlayStat? statFor(Song s) => _plays[s.id];

  /// Ouvidas, da mais recente para a mais antiga.
  List<PlayStat> get recent =>
      _plays.values.toList()..sort((a, b) => b.last.compareTo(a.last));

  /// Buscas, da mais recente para a mais antiga.
  List<SearchEntry> get searches =>
      [..._searches]..sort((a, b) => b.last.compareTo(a.last));

  Set<String> get dismissed => Set.unmodifiable(_dismissed);
  Map<String, int> get dislikedArtists => Map.unmodifiable(_dislikedArtists);
  int timesShown(Song s) => _shown[s.id] ?? 0;

  bool get isEmpty => _plays.isEmpty && _searches.isEmpty;

  /// Começou a tocar.
  void recordStart(Song s) {
    final t = _now();
    final st = _plays.putIfAbsent(s.id, () => PlayStat(s, first: t, last: t));
    st
      ..song = s
      ..plays += 1
      ..last = t;
    _shown.remove(s.id);
    _changed();
  }

  /// Parou de tocar (trocou de música ou acabou). [listened] é até onde foi.
  void recordEnd(Song s, Duration listened, Duration total) {
    final st = _plays[s.id];
    if (st == null) return;
    final secs = listened.inSeconds;
    final frac = total.inSeconds > 0 ? secs / total.inSeconds : 0.0;
    if (frac >= 0.6 || secs >= 180) {
      st.completes += 1;
    } else if (secs < 30 && frac < 0.4) {
      st.skips += 1;
    } else {
      return;
    }
    _changed();
  }

  /// Uma busca de verdade (apertou Enter ou tocou um resultado).
  void recordSearch(String query, {Song? picked}) {
    final q = query.trim();
    if (q.isEmpty) return;
    final key = q.toLowerCase();
    final t = _now();
    var e = _searches.where((e) => e.query.toLowerCase() == key).firstOrNull;
    if (e == null) {
      e = SearchEntry(q, t);
      _searches.add(e);
    } else {
      e
        ..last = t
        ..count += 1;
    }
    if (picked != null && !e.picks.contains(picked.id)) {
      e.picks.add(picked.id);
      if (e.picks.length > 10) e.picks.removeAt(0);
    }
    _changed();
  }

  void removeSearch(String query) {
    _searches.removeWhere((e) => e.query == query);
    _changed();
  }

  /// "Não curti": some das sugestões e conta contra o artista.
  void dismiss(Song s, String artistKey) {
    _dismissed.add(s.id);
    _dislikedArtists.update(artistKey, (n) => n + 1, ifAbsent: () => 1);
    _changed();
  }

  /// As sugestões que apareceram (para irem rodando).
  void markShown(Iterable<Song> songs) {
    for (final s in songs) {
      _shown.update(s.id, (n) => n + 1, ifAbsent: () => 1);
    }
    if (_shown.length > 600) {
      final extra = _shown.keys.take(_shown.length - 600).toList();
      extra.forEach(_shown.remove);
    }
    _save();
  }

  void clear() {
    _plays.clear();
    _searches.clear();
    _dismissed.clear();
    _dislikedArtists.clear();
    _shown.clear();
    _changed();
  }

  void _changed() {
    _version++;
    _trim();
    _save();
    notifyListeners();
  }

  void _trim() {
    if (_plays.length > maxSongs) {
      final old = recent.skip(maxSongs).map((s) => s.song.id).toList();
      old.forEach(_plays.remove);
    }
    if (_searches.length > maxSearches) {
      final keep = searches.take(maxSearches).toSet();
      _searches.retainWhere(keep.contains);
    }
  }

  void _save() => _prefs.setString(
    _kKey,
    jsonEncode({
      'plays': [for (final s in _plays.values) s.toJson()],
      'searches': [for (final s in _searches) s.toJson()],
      'dismissed': _dismissed.toList(),
      'artists': _dislikedArtists,
      'shown': _shown,
    }),
  );

  void _load() {
    final raw = _prefs.getString(_kKey);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      for (final e in j['plays'] as List? ?? const []) {
        final st = PlayStat.fromJson(e as Map<String, dynamic>);
        _plays[st.song.id] = st;
      }
      for (final e in j['searches'] as List? ?? const []) {
        _searches.add(SearchEntry.fromJson(e as Map<String, dynamic>));
      }
      _dismissed.addAll([for (final d in j['dismissed'] as List? ?? []) '$d']);
      (j['artists'] as Map? ?? const {}).forEach(
        (k, v) => _dislikedArtists['$k'] = (v as num).toInt(),
      );
      (j['shown'] as Map? ?? const {}).forEach(
        (k, v) => _shown['$k'] = (v as num).toInt(),
      );
    } catch (e) {
      debugPrint('KawaiiSongs: histórico estragado, começando do zero ($e)');
    }
  }
}
