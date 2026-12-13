import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/song.dart';
import 'en.dart';
import 'ja.dart';

/// Idiomas do app. O texto em português é a própria chave: no código fica
/// `context.tr('Início')`, e os outros idiomas são tabelas de tradução.
enum AppLanguage {
  system('system'),
  pt('pt'),
  en('en'),
  ja('ja');

  const AppLanguage(this.code);
  final String code;

  static AppLanguage byCode(String? code) => AppLanguage.values.firstWhere(
    (l) => l.code == code,
    orElse: () => AppLanguage.system,
  );

  /// Nome do idioma escrito nele mesmo (como nos celulares).
  String get nativeName => switch (this) {
    system => '',
    pt => 'Português',
    en => 'English',
    ja => '日本語',
  };
}

/// Idiomas com tradução (o primeiro é o padrão).
const supportedLanguageCodes = ['pt', 'en', 'ja'];

/// Escolhe o idioma: o que a pessoa escolheu, ou o do aparelho se tivermos,
/// ou português.
String resolveLanguage(AppLanguage choice, Locale? device) {
  if (choice != AppLanguage.system) return choice.code;
  final code = device?.languageCode;
  return supportedLanguageCodes.contains(code) ? code! : 'pt';
}

const _tables = <String, Map<String, String>>{'en': enStrings, 'ja': jaStrings};

/// Traduz [key] (o texto em português) e troca `{nome}` pelos [args].
String translate(String code, String key, [Map<String, Object?>? args]) {
  var text = _tables[code]?[key] ?? key;
  if (args != null) {
    for (final e in args.entries) {
      text = text.replaceAll('{${e.key}}', '${e.value}');
    }
  }
  return text;
}

/// Leva o idioma atual para a árvore de widgets.
class LangScope extends InheritedWidget {
  const LangScope({super.key, required this.code, required super.child});

  final String code;

  static String of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LangScope>()?.code ?? 'pt';

  @override
  bool updateShouldNotify(LangScope old) => old.code != code;
}

extension TrContext on BuildContext {
  /// Código do idioma em uso: pt, en ou ja.
  String get lang => LangScope.of(this);

  /// Texto traduzido. Ex.: `context.tr('{n} músicas', {'n': 3})`.
  String tr(String key, [Map<String, Object?>? args]) =>
      translate(LangScope.of(this), key, args);

  /// "1 música" / "3 músicas", nos três idiomas.
  String songs(int n) => n == 1 ? tr('1 música') : tr('{n} músicas', {'n': n});
}

/// Um texto para mostrar, ainda sem idioma: serviços guardam isto e a tela
/// traduz na hora de desenhar.
class Msg {
  const Msg(this.key, [this.args]);
  final String key;
  final Map<String, Object?>? args;

  String of(BuildContext context) => context.tr(key, args);

  /// Em português (para logs e testes).
  @override
  String toString() => translate('pt', key, args);

  @override
  bool operator ==(Object other) =>
      other is Msg && other.key == key && mapEquals(other.args, args);

  @override
  int get hashCode => Object.hash(key, args?.length);
}

extension SongL10n on Song {
  /// Artista para mostrar ("Artista desconhecido" traduzido).
  String artistIn(BuildContext context) =>
      artist == Song.unknownArtist ? context.tr(artist) : artist;
}
