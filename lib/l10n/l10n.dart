import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../models/song.dart';
import 'en.dart';
import 'ja.dart';
import 'es.dart';
import 'fr.dart';
import 'de.dart';
import 'nl.dart';
import 'sv.dart';
import 'is.dart';
import 'ga.dart';
import 'sco.dart';
import 'la.dart';
import 'eo.dart';
import 'ru.dart';
import 'mn.dart';
import 'he.dart';
import 'yi.dart';
import 'ar.dart';
import 'ko.dart';
import 'zh.dart';
import 'yue.dart';
import 'gn.dart';
import 'yrl.dart';
import 'tok.dart';
import 'it.dart';
import 'ro.dart';
import 'pl.dart';
import 'lt.dart';
import 'et.dart';
import 'hy.dart';
import 'fa.dart';
import 'nds.dart';
import 'hrx.dart';
import 'qhv.dart';
import 'af.dart';
import 'niu.dart';
import 'lad.dart';
import 'tlh.dart';
import 'qna.dart';
import 'qya.dart';
import 'sjn.dart';
import 'qmd.dart';
import 'qsm.dart';

/// Idiomas do app. O texto em português é a própria chave: no código fica
/// `context.tr('Início')`, e os outros idiomas são tabelas de tradução.
enum AppLanguage {
  system('system', '', '', Locale('pt')),
  pt('pt', 'Português', 'português', Locale('pt')),
  en('en', 'English', 'inglês', Locale('en')),
  ja('ja', '日本語', 'japonês', Locale('ja')),
  es('es', 'Español', 'espanhol', Locale('es')),
  fr('fr', 'Français', 'francês', Locale('fr')),
  it('it', 'Italiano', 'italiano', Locale('it')),
  ro('ro', 'Română', 'romeno', Locale('ro')),
  de('de', 'Deutsch', 'alemão', Locale('de')),
  nl('nl', 'Nederlands', 'holandês', Locale('nl')),
  af('af', 'Afrikaans', 'africâner', Locale('af')),
  sv('sv', 'Svenska', 'sueco', Locale('sv')),
  is_('is', 'Íslenska', 'islandês', Locale('is')),
  ga('ga', 'Gaeilge', 'irlandês', Locale('ga')),
  sco('sco', 'Scots', 'escocês', Locale('en')),
  la('la', 'Latina', 'latim', Locale('it')),
  eo('eo', 'Esperanto', 'esperanto', Locale('en')),
  pl('pl', 'Polski', 'polonês', Locale('pl')),
  lt('lt', 'Lietuvių', 'lituano', Locale('lt')),
  et('et', 'Eesti', 'estoniano', Locale('et')),
  ru('ru', 'Русский', 'russo', Locale('ru')),
  mn('mn', 'Монгол', 'mongol', Locale('mn')),
  hy('hy', 'Հայերեն', 'armênio', Locale('hy')),
  he('he', 'עברית', 'hebraico', Locale('he')),
  yi('yi', 'ייִדיש', 'iídiche', Locale('he')),
  lad('lad', 'Djudeo-espanyol', 'ladino', Locale('es')),
  ar('ar', 'العربية', 'árabe', Locale('ar')),
  fa('fa', 'فارسی', 'farsi', Locale('fa')),
  ko('ko', '한국어', 'coreano', Locale('ko')),
  zh(
    'zh',
    '中文（普通话）',
    'mandarim',
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  ),
  yue(
    'yue',
    '粵語',
    'cantonês',
    Locale.fromSubtags(
      languageCode: 'zh',
      scriptCode: 'Hant',
      countryCode: 'HK',
    ),
  ),
  niu('niu', 'Vagahau Niuē', 'niueano', Locale('en')),
  gn('gn', 'Avañe\'ẽ', 'guarani', Locale('es')),
  yrl('yrl', 'Nheengatu', 'nheengatu', Locale('pt')),
  nds('nds', 'Pomerisch', 'pomerano', Locale('pt')),
  hrx('hrx', 'Hunsrik', 'hunsrik', Locale('pt')),
  tok('tok', 'toki pona', 'toki pona', Locale('en')),

  /// Alto Valiriano, com palavras do dicionário aberto (MIT) das palavras
  /// que o criador da língua publicou.
  qhv('qhv', 'Valyrio Ēngos', 'alto valiriano', Locale('pt')),

  /// Klingon (Star Trek).
  tlh('tlh', 'tlhIngan Hol', 'klingon', Locale('pt')),

  /// Na'vi (Avatar). O código é de uso privado.
  qna('qna', "Lì'fya leNa'vi", "na'vi", Locale('pt')),

  /// As duas línguas élficas do Tolkien.
  qya('qya', 'Quenya', 'quenya', Locale('pt')),
  sjn('sjn', 'Sindarin', 'sindarin', Locale('pt')),

  /// Mandaloriano (Star Wars). O código é de uso privado.
  qmd('qmd', "Mando'a", 'mandaloriano', Locale('pt')),

  /// Simlish: é de brincadeira mesmo, a língua não tem sentido de propósito.
  qsm('qsm', 'Simlish', 'simlish', Locale('pt'));

  const AppLanguage(this.code, this.nativeName, this.ptName, this.material);

  /// Código usado nas tabelas e no que fica salvo.
  final String code;

  /// Nome do idioma escrito nele mesmo (como nos celulares).
  final String nativeName;

  /// Nome em português (a chave para traduzir o nome do idioma).
  final String ptName;

  /// O idioma dos botões do sistema (o Flutter não tem todos): o mais
  /// parecido. Também decide se o app vira da direita para a esquerda.
  final Locale material;

  static AppLanguage byCode(String? code) => AppLanguage.values.firstWhere(
    (l) => l.code == code,
    orElse: () => AppLanguage.system,
  );

  /// Lê da direita para a esquerda (hebraico, iídiche, árabe, farsi).
  bool get rtl => const {'he', 'yi', 'ar', 'fa'}.contains(code);
}

/// Idiomas com tradução (o primeiro é o padrão).
final supportedLanguageCodes = [
  for (final l in AppLanguage.values)
    if (l != AppLanguage.system) l.code,
];

/// Os idiomas dos botões do sistema, sem repetir.
final materialLocales = {for (final l in AppLanguage.values) l.material}
    .toList();

/// Escolhe o idioma: o que a pessoa escolheu, ou o do aparelho se tivermos,
/// ou português.
String resolveLanguage(AppLanguage choice, Locale? device) {
  if (choice != AppLanguage.system) return choice.code;
  if (device == null) return 'pt';
  var code = switch (device.languageCode) {
    'iw' => 'he', // nomes antigos do Android
    'ji' => 'yi',
    final c => c,
  };
  if (code == 'zh' &&
      (device.countryCode == 'HK' || device.countryCode == 'MO')) {
    code = 'yue';
  }
  return supportedLanguageCodes.contains(code) ? code : 'pt';
}

/// As tabelas de tradução, por código (português não tem: é a chave).
const translationTables = <String, Map<String, String>>{
  'en': enStrings,
  'ja': jaStrings,
  'es': esStrings,
  'fr': frStrings,
  'de': deStrings,
  'nl': nlStrings,
  'sv': svStrings,
  'is': isStrings,
  'ga': gaStrings,
  'sco': scoStrings,
  'la': laStrings,
  'eo': eoStrings,
  'ru': ruStrings,
  'mn': mnStrings,
  'he': heStrings,
  'yi': yiStrings,
  'ar': arStrings,
  'ko': koStrings,
  'zh': zhStrings,
  'yue': yueStrings,
  'gn': gnStrings,
  'yrl': yrlStrings,
  'tok': tokStrings,
  'it': itStrings,
  'ro': roStrings,
  'pl': plStrings,
  'lt': ltStrings,
  'et': etStrings,
  'hy': hyStrings,
  'fa': faStrings,
  'nds': ndsStrings,
  'hrx': hrxStrings,
  'qhv': qhvStrings,
  'af': afStrings,
  'niu': niuStrings,
  'lad': ladStrings,
  'tlh': tlhStrings,
  'qna': qnaStrings,
  'qya': qyaStrings,
  'sjn': sjnStrings,
  'qmd': qmdStrings,
  'qsm': qsmStrings,
};

/// Traduz [key] (o texto em português) e troca `{nome}` pelos [args].
String translate(String code, String key, [Map<String, Object?>? args]) {
  var text = translationTables[code]?[key] ?? key;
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
  /// Código do idioma em uso: pt, en, ja, ko…
  String get lang => LangScope.of(this);

  /// Texto traduzido. Ex.: `context.tr('{n} músicas', {'n': 3})`.
  String tr(String key, [Map<String, Object?>? args]) =>
      translate(LangScope.of(this), key, args);

  /// "1 música" / "3 músicas", em cada idioma.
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
