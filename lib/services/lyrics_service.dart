import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import '../models/lyrics.dart';
import '../models/song.dart';

/// Um lugar onde procurar letras.
abstract class LyricsSource {
  /// Devolve a letra, ou null se não achou. Pode lançar erro (ex.: sem internet).
  Future<Lyrics?> find(Song song, {Duration? duration});
}

/// Arquivo `.lrc` com o mesmo nome da música, na mesma pasta
/// (ex.: `Bolinho & Cia - Estrelinhas.lrc` ao lado do `.mp3`).
class LocalLrcSource implements LyricsSource {
  const LocalLrcSource();

  @override
  Future<Lyrics?> find(Song song, {Duration? duration}) async {
    if (song.isOnline) return null;
    for (final ext in const ['.lrc', '.LRC']) {
      final f = File(p.setExtension(song.path, ext));
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        final l = parseLrc(
          utf8.decode(bytes, allowMalformed: true),
          source: 'arquivo .lrc',
        );
        if (!l.isEmpty) return l;
      }
    }
    return null;
  }
}

/// [LRCLIB](https://lrclib.net): banco aberto e gratuito de letras
/// sincronizadas, sem chave e sem cadastro.
class LrcLibSource implements LyricsSource {
  LrcLibSource({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const _headers = {'User-Agent': 'KawaiiSongs/1.0'};
  static const _timeout = Duration(seconds: 12);

  @override
  Future<Lyrics?> find(Song song, {Duration? duration}) async {
    final title = song.title.trim();
    final artist = cleanArtist(song.artist);
    final knownArtist = artist.isNotEmpty && artist != 'Artista desconhecido';
    final secs = (song.duration ?? duration)?.inSeconds;

    // 1) Busca exata (título + artista + duração).
    if (knownArtist) {
      final res = await _client
          .get(
            Uri.https('lrclib.net', '/api/get', {
              'track_name': title,
              'artist_name': artist,
              if (secs != null && secs > 0) 'duration': '$secs',
            }),
            headers: _headers,
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final l = fromJson(
          jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true)),
        );
        if (l != null) return l;
      } else if (res.statusCode != 404) {
        throw HttpException('LRCLIB respondeu ${res.statusCode}');
      }
    }

    // 2) Busca aproximada; fica com a mais parecida.
    final res = await _client
        .get(
          Uri.https('lrclib.net', '/api/search', {
            'track_name': title,
            if (knownArtist) 'artist_name': artist,
          }),
          headers: _headers,
        )
        .timeout(_timeout);
    if (res.statusCode != 200) {
      throw HttpException('LRCLIB respondeu ${res.statusCode}');
    }
    final list = jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true));
    if (list is! List || list.isEmpty) return null;
    final best = pickBest(list.whereType<Map<String, dynamic>>(), secs);
    return best == null ? null : fromJson(best);
  }

  /// Prefere letras sincronizadas e com a duração mais parecida.
  @visibleForTesting
  static Map<String, dynamic>? pickBest(
    Iterable<Map<String, dynamic>> items,
    int? secs,
  ) {
    Map<String, dynamic>? best;
    var bestScore = double.infinity;
    for (final it in items) {
      final d = (it['duration'] as num?)?.toDouble();
      if (secs != null && d != null && (d - secs).abs() > 15) continue;
      var score = secs != null && d != null ? (d - secs).abs() : 5.0;
      if (it['syncedLyrics'] is! String) score += 100;
      if (it['instrumental'] != true &&
          it['syncedLyrics'] is! String &&
          it['plainLyrics'] is! String) {
        continue;
      }
      if (score < bestScore) {
        bestScore = score;
        best = it;
      }
    }
    return best;
  }

  @visibleForTesting
  static Lyrics? fromJson(Object? json) {
    if (json is! Map) return null;
    if (json['instrumental'] == true) {
      return const Lyrics.instrumental(source: 'LRCLIB');
    }
    final synced = json['syncedLyrics'];
    if (synced is String && synced.trim().isNotEmpty) {
      final l = parseLrc(synced, source: 'LRCLIB');
      if (!l.isEmpty) return l;
    }
    final plain = json['plainLyrics'];
    if (plain is String && plain.trim().isNotEmpty) {
      return Lyrics.plain(plain, source: 'LRCLIB');
    }
    return null;
  }
}

enum LyricsState { idle, loading, found, notFound, error }

/// Procura a letra de cada música (primeiro no aparelho, depois no LRCLIB)
/// e guarda as últimas na memória.
class LyricsService extends ChangeNotifier {
  LyricsService(this.sources);

  final List<LyricsSource> sources;
  final _cache = <String, Lyrics?>{};
  final _loading = <String>{};
  final _failed = <String>{};
  static const _maxCached = 60;

  LyricsState stateFor(Song song) {
    if (_loading.contains(song.id)) return LyricsState.loading;
    if (_failed.contains(song.id)) return LyricsState.error;
    if (!_cache.containsKey(song.id)) return LyricsState.idle;
    return _cache[song.id] == null ? LyricsState.notFound : LyricsState.found;
  }

  Lyrics? lyricsFor(Song song) => _cache[song.id];

  /// Começa a procurar, se ainda não procurou. Pode chamar à vontade.
  Future<void> ensure(Song song, {Duration? duration}) async {
    if (stateFor(song) != LyricsState.idle) return;
    await _load(song, duration);
  }

  /// Tenta de novo depois de um erro (ex.: a internet voltou).
  Future<void> retry(Song song, {Duration? duration}) async {
    _failed.remove(song.id);
    _cache.remove(song.id);
    await _load(song, duration);
  }

  Future<void> _load(Song song, Duration? duration) async {
    _loading.add(song.id);
    notifyListeners();
    Lyrics? found;
    Object? error;
    for (final s in sources) {
      try {
        final l = await s.find(song, duration: duration);
        if (l != null && !l.isEmpty) {
          found = l;
          break;
        }
      } catch (e) {
        error ??= e;
      }
    }
    _loading.remove(song.id);
    if (found == null && error != null) {
      debugPrint('KawaiiSongs: letra não carregou: $error');
      _failed.add(song.id);
    } else {
      _cache.remove(song.id);
      _cache[song.id] = found;
      while (_cache.length > _maxCached) {
        _cache.remove(_cache.keys.first);
      }
    }
    notifyListeners();
  }
}
