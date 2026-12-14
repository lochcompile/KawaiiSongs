import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kawaii_songs/l10n/en.dart';
import 'package:kawaii_songs/l10n/ja.dart';
import 'package:kawaii_songs/l10n/l10n.dart';

/// Os textos do app que passam por tradução: tr('...'), Msg('...') e as
/// listas de nomes (temas, climas, equalizador).
Set<String> keysInCode() {
  final keys = <String>{};
  const str = r"'(?:[^'\\]|\\.)*'";
  final call = RegExp(
    r'(?:\btr|\bMsg|EqPreset\([^,]+,|\((?:null|MusicFilter\.\w+),|tagline:|name:)\s*\(?\s*'
    '($str(?:\\s*$str)*)',
  );
  final piece = RegExp(str);
  for (final f in Directory('lib').listSync(recursive: true)) {
    if (f is! File || !f.path.endsWith('.dart') || f.path.contains('l10n')) {
      continue;
    }
    for (final m in call.allMatches(f.readAsStringSync())) {
      final k = [
        for (final p in piece.allMatches(m[1]!))
          p[0]!.substring(1, p[0]!.length - 1),
      ].join().replaceAll(r"\'", "'").replaceAll(r'\n', '\n');
      if (k.contains(r'$')) continue; // texto montado, não é chave
      keys.add(k);
    }
  }
  return keys;
}

void main() {
  test('inglês e japonês têm as mesmas chaves', () {
    expect(enStrings.keys.toSet(), jaStrings.keys.toSet());
  });

  test('toda chave usada no app tem tradução', () {
    final keys = keysInCode();
    expect(keys.length, greaterThan(150));
    final known = enStrings.keys.toSet();
    final missing = keys.where((k) => !known.contains(k)).toList();
    expect(missing, isEmpty, reason: 'faltam em en/ja: $missing');
  });

  test('as traduções mantêm os {campos}', () {
    final field = RegExp(r'\{\w+\}');
    Set<String> fields(String s) =>
        field.allMatches(s).map((m) => m[0]!).toSet();
    for (final k in enStrings.keys) {
      expect(fields(enStrings[k]!), fields(k), reason: 'en: $k');
      expect(fields(jaStrings[k]!), fields(k), reason: 'ja: $k');
    }
  });

  test('traduz, preenche campos e cai no português', () {
    expect(translate('en', 'Início'), 'Home');
    expect(translate('ja', 'Início'), 'ホーム');
    expect(translate('pt', '{n} músicas', {'n': 3}), '3 músicas');
    expect(translate('ja', '{n} músicas', {'n': 3}), '3曲');
    expect(translate('en', 'texto que não existe'), 'texto que não existe');
  });

  test('escolhe o idioma: o escolhido, senão o do aparelho, senão pt', () {
    expect(resolveLanguage(AppLanguage.ja, const Locale('en')), 'ja');
    expect(resolveLanguage(AppLanguage.system, const Locale('en', 'US')), 'en');
    expect(resolveLanguage(AppLanguage.system, const Locale('ja')), 'ja');
    expect(resolveLanguage(AppLanguage.system, const Locale('fi')), 'pt');
    expect(resolveLanguage(AppLanguage.system, const Locale('fr', 'CA')), 'fr');
    expect(resolveLanguage(AppLanguage.system, const Locale('zh', 'CN')), 'zh');
    expect(
      resolveLanguage(AppLanguage.system, const Locale('zh', 'HK')),
      'yue',
    );
    expect(resolveLanguage(AppLanguage.system, const Locale('iw')), 'he');
    expect(resolveLanguage(AppLanguage.system, const Locale('pl')), 'pl');
    expect(resolveLanguage(AppLanguage.system, const Locale('fa', 'IR')), 'fa');
    expect(AppLanguage.fa.rtl, isTrue);
    expect(resolveLanguage(AppLanguage.ko, const Locale('en')), 'ko');
    expect(resolveLanguage(AppLanguage.system, null), 'pt');
  });

  test('todos os idiomas têm todas as chaves, com os {campos}', () {
    final field = RegExp(r'\{\w+\}');
    Set<String> fields(String s) =>
        field.allMatches(s).map((m) => m[0]!).toSet();
    final keys = enStrings.keys.toSet();
    expect(translationTables.keys.toSet(), {
      for (final c in supportedLanguageCodes)
        if (c != 'pt') c,
    });
    for (final MapEntry(key: code, value: table) in translationTables.entries) {
      expect(table.keys.toSet(), keys, reason: code);
      for (final k in keys) {
        expect(fields(table[k]!), fields(k), reason: '$code: $k');
        expect(table[k]!.trim(), isNotEmpty, reason: '$code: $k');
      }
    }
  });

  test('cada idioma tem o seu nome traduzido em todos os outros', () {
    for (final l in AppLanguage.values) {
      if (l == AppLanguage.system) continue;
      for (final table in translationTables.values) {
        expect(table.containsKey(l.ptName), isTrue, reason: l.ptName);
      }
    }
    expect(translate('ko', 'Início'), '홈');
    expect(translate('es', '{n} músicas', {'n': 3}), contains('3'));
  });
}
