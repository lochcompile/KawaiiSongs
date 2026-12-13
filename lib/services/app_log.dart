import 'package:flutter/foundation.dart';

/// Uma linha do registro.
class LogLine {
  const LogLine(this.time, this.tag, this.text);
  final DateTime time;
  final String tag;
  final String text;

  @override
  String toString() {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(time.hour)}:${two(time.minute)}:${two(time.second)} '
        '[$tag] $text';
  }
}

/// Registro (log) do que o app fez: o que buscou, o que pediu ao Spotify /
/// YouTube Music, o que eles tocaram e os erros. Fica só na memória (some ao
/// fechar o app) e aparece em Ajustes › Ver registro.
class AppLog extends ChangeNotifier {
  AppLog({this.max = 400});

  final int max;
  final List<LogLine> _lines = [];

  List<LogLine> get lines => List.unmodifiable(_lines);

  void add(String tag, String text) {
    _lines.add(LogLine(DateTime.now(), tag, text));
    if (_lines.length > max) _lines.removeRange(0, _lines.length - max);
    debugPrint('[$tag] $text');
    notifyListeners();
  }

  void clear() {
    _lines.clear();
    notifyListeners();
  }

  String get text => _lines.join('\n');
}

/// O registro do app (um só).
final appLog = AppLog();
