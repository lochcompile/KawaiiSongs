/// Uma linha da letra. Em letras sincronizadas, [time] diz quando ela começa.
class LyricLine {
  const LyricLine(this.time, this.text);
  final Duration time;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is LyricLine && other.time == time && other.text == text;

  @override
  int get hashCode => Object.hash(time, text);

  @override
  String toString() => 'LyricLine($time, $text)';
}

/// A letra de uma música: sincronizada (com tempos) ou simples (só o texto).
class Lyrics {
  const Lyrics({
    required this.lines,
    required this.synced,
    required this.source,
    this.instrumental = false,
  });

  /// Letra simples, sem tempos.
  factory Lyrics.plain(String text, {required String source}) => Lyrics(
    lines: [
      for (final l in text.split(RegExp(r'\r?\n')))
        LyricLine(Duration.zero, l.trim()),
    ],
    synced: false,
    source: source,
  );

  const Lyrics.instrumental({required this.source})
    : lines = const [],
      synced = false,
      instrumental = true;

  final List<LyricLine> lines;
  final bool synced;
  final bool instrumental;

  /// De onde veio a letra (ex.: "LRCLIB", "arquivo .lrc").
  final String source;

  bool get isEmpty => lines.every((l) => l.text.isEmpty) && !instrumental;

  /// Índice da linha que está tocando em [position], ou -1 antes da primeira.
  int indexAt(Duration position) {
    if (!synced || lines.isEmpty) return -1;
    var lo = 0, hi = lines.length - 1, found = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].time <= position) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return found;
  }
}

final _stamp = RegExp(r'\[(\d{1,3}):(\d{1,2})(?:[.:](\d{1,3}))?\]');
final _offset = RegExp(r'^\[offset:\s*([+-]?\d+)\s*\]', caseSensitive: false);
final _tag = RegExp(r'^\[[a-zA-Z#]+:.*\]$');

/// Lê uma letra no formato LRC (`[01:23.45]texto`).
///
/// Aceita vários tempos na mesma linha, a etiqueta `[offset:]` (em ms) e ignora
/// as etiquetas de informação (`[ar:]`, `[ti:]`...). Se não houver nenhum
/// tempo, devolve a letra como texto simples.
Lyrics parseLrc(String text, {String source = 'LRC'}) {
  var offset = 0;
  final out = <LyricLine>[];
  final plain = <String>[];
  for (final raw in text.split(RegExp(r'\r?\n'))) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final off = _offset.firstMatch(line);
    if (off != null) {
      offset = int.parse(off.group(1)!);
      continue;
    }
    final stamps = <Duration>[];
    var rest = line;
    while (true) {
      final m = _stamp.matchAsPrefix(rest);
      if (m == null) break;
      final frac = m.group(3) ?? '0';
      final ms = switch (frac.length) {
        1 => int.parse(frac) * 100,
        2 => int.parse(frac) * 10,
        _ => int.parse(frac),
      };
      stamps.add(
        Duration(
          minutes: int.parse(m.group(1)!),
          seconds: int.parse(m.group(2)!),
          milliseconds: ms,
        ),
      );
      rest = rest.substring(m.end).trimLeft();
    }
    if (stamps.isEmpty) {
      if (!_tag.hasMatch(line)) plain.add(line);
      continue;
    }
    for (final s in stamps) {
      out.add(LyricLine(s, rest));
    }
  }
  if (out.isEmpty) {
    return Lyrics.plain(plain.join('\n'), source: source);
  }
  // Um [offset:] positivo adianta a letra.
  final shifted = [
    for (final l in out)
      LyricLine(
        Duration(
          milliseconds: (l.time.inMilliseconds - offset).clamp(0, 1 << 31),
        ),
        l.text,
      ),
  ]..sort((a, b) => a.time.compareTo(b.time));
  return Lyrics(lines: shifted, synced: true, source: source);
}
