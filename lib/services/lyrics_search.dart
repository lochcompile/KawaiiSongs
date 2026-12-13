import 'dart:async';

import '../models/song.dart';
import 'lyrics_service.dart';
import 'online_music.dart';

/// Uma música achada pela letra. [line] é o trecho que bateu (null quando
/// não deu para conferir a letra).
class LyricHit {
  const LyricHit(this.song, {this.line, this.match = 0});
  final Song song;
  final String? line;

  /// 0 a 1: quanto do que foi digitado aparece na letra.
  final double match;

  bool get verified => line != null;
}

const _accents = {
  'á': 'a',
  'à': 'a',
  'â': 'a',
  'ã': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'í': 'i',
  'ì': 'i',
  'î': 'i',
  'ï': 'i',
  'ó': 'o',
  'ò': 'o',
  'ô': 'o',
  'õ': 'o',
  'ö': 'o',
  'ú': 'u',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ñ': 'n',
  '’': "'",
};

/// Minúsculas, sem acento e sem pontuação.
String normalizeLyric(String s) {
  final b = StringBuffer();
  for (final ch in s.toLowerCase().split('')) {
    b.write(_accents[ch] ?? ch);
  }
  return b
      .toString()
      .replaceAll(RegExp(r"[^\p{L}\p{N}']+", unicode: true), ' ')
      .trim();
}

/// Japonês, chinês e coreano não separam palavras com espaço.
bool _isCjk(String s) => RegExp(r'[぀-ヿ㐀-鿿가-힯]').hasMatch(s);

/// Quanto do [snippet] aparece em [text] (0 a 1).
double lyricMatch(String snippet, String text) {
  final a = normalizeLyric(snippet);
  final b = normalizeLyric(text);
  if (a.isEmpty || b.isEmpty) return 0;
  if (_isCjk(a)) {
    // Compara pedacinhos de 2 letras.
    final x = a.replaceAll(' ', ''), y = b.replaceAll(' ', '');
    if (y.contains(x)) return 1;
    final grams = {
      for (var i = 0; i < x.length - 1; i++) x.substring(i, i + 2),
    };
    if (grams.isEmpty) return 0;
    final hit = grams.where(y.contains).length;
    return hit / grams.length;
  }
  if (b.contains(a)) return 1;
  final words = a.split(' ').where((w) => w.length > 1).toSet();
  if (words.isEmpty) return 0;
  final have = b.split(' ').toSet();
  return words.where(have.contains).length / words.length;
}

/// O melhor trecho da letra para o que foi digitado (uma linha ou duas
/// seguidas, porque às vezes a frase quebra no meio).
(String, double)? bestLyricLine(String snippet, List<String> lines) {
  (String, double)? best;
  final clean = [for (final l in lines) l.trim()]
    ..removeWhere((l) => l.isEmpty);
  for (var i = 0; i < clean.length; i++) {
    for (final text in [
      clean[i],
      if (i + 1 < clean.length) '${clean[i]} / ${clean[i + 1]}',
    ]) {
      final m = lyricMatch(snippet, text.replaceAll(' / ', ' '));
      // Duas linhas só ganham se melhorarem de verdade.
      final adj = text.contains(' / ') ? m - 0.05 : m;
      if (best == null || adj > best.$2) best = (text, adj);
    }
  }
  return best;
}

/// "Aparece na letra": para quando a pessoa lembra só de um pedaço.
///
/// O YouTube acha vídeos com a frase (vídeos de letra costumam ter a letra
/// no título ou na descrição). Depois conferimos com a letra do LRCLIB e
/// mostramos a linha que bateu, com as conferidas primeiro.
Future<List<LyricHit>> searchByLyrics(
  String snippet, {
  required OnlineMusic online,
  required LyricsService lyrics,
  int check = 8,
  double threshold = 0.6,
}) async {
  final q = snippet.trim();
  if (q.isEmpty) return [];
  final found = await online.search('$q lyrics');
  final seen = <String>{};
  final candidates = [
    for (final s in found)
      if (seen.add('${s.artist}|${s.title}'.toLowerCase())) s,
  ];

  final checked = await Future.wait([
    for (final s in candidates.take(check))
      () async {
        try {
          await lyrics
              .ensure(s, duration: s.duration)
              .timeout(const Duration(seconds: 12));
          final l = lyrics.lyricsFor(s);
          if (l == null || l.instrumental) return LyricHit(s);
          final best = bestLyricLine(q, [for (final x in l.lines) x.text]);
          if (best == null || best.$2 < threshold) return LyricHit(s);
          return LyricHit(s, line: best.$1, match: best.$2);
        } catch (_) {
          return LyricHit(s);
        }
      }(),
  ]);

  final verified = checked.where((h) => h.verified).toList()
    ..sort((a, b) => b.match.compareTo(a.match));
  return [
    ...verified,
    ...checked.where((h) => !h.verified),
    for (final s in candidates.skip(check)) LyricHit(s),
  ];
}
