import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../theme/kawaii_theme.dart';

/// Por onde tocam as músicas online (as da busca do YouTube Music).
enum PlayVia {
  /// Direto do YouTube (o YouTube costuma barrar).
  direct,

  /// App do Spotify (Premium: sem anúncios).
  spotify,

  /// App oficial do YouTube Music (Premium: sem anúncios).
  youtubeMusic;

  static PlayVia byName(String? n) =>
      values.firstWhere((v) => v.name == n, orElse: () => direct);
}

class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs)
    : _palette = KawaiiThemes.byId(_prefs.getString(_kTheme)),
      _language = AppLanguage.byCode(_prefs.getString(_kLanguage)),
      _playVia = PlayVia.byName(_prefs.getString(_kPlayVia)),
      _spotifyClientId = _prefs.getString(_kSpotifyId) ?? '';

  static const _kTheme = 'settings.theme';
  static const _kLanguage = 'settings.language';
  static const _kPlayVia = 'settings.playVia';
  static const _kSpotifyId = 'settings.spotifyClientId';
  PlayVia _playVia;
  String _spotifyClientId;

  PlayVia get playVia => _playVia;

  /// Por onde tocar, lido direto do aparelho.
  static PlayVia playViaIn(SharedPreferences prefs) =>
      PlayVia.byName(prefs.getString(_kPlayVia));

  /// O Client ID guardado (para quem não tem o SettingsService por perto).
  static String spotifyClientIdIn(SharedPreferences prefs) =>
      prefs.getString(_kSpotifyId) ?? '';

  /// O Client ID do app cadastrado no painel do Spotify (vazio: o padrão).
  String get spotifyClientId => _spotifyClientId;

  void setPlayVia(PlayVia v) {
    if (v == _playVia) return;
    _playVia = v;
    _prefs.setString(_kPlayVia, v.name);
    notifyListeners();
  }

  void setSpotifyClientId(String id) {
    final t = id.trim();
    if (t == _spotifyClientId) return;
    _spotifyClientId = t;
    _prefs.setString(_kSpotifyId, t);
    notifyListeners();
  }

  final SharedPreferences _prefs;
  KawaiiPalette _palette;
  AppLanguage _language;

  KawaiiPalette get palette => _palette;

  /// Idioma escolhido (ou "o do aparelho").
  AppLanguage get language => _language;

  /// Próximo tema da lista (o botão de trocar tema).
  KawaiiPalette nextTheme() {
    final all = KawaiiThemes.all;
    final i = all.indexWhere((t) => t.id == _palette.id);
    setTheme(all[(i + 1) % all.length]);
    return _palette;
  }

  void setTheme(KawaiiPalette p) {
    if (p.id == _palette.id) return;
    _palette = p;
    _prefs.setString(_kTheme, p.id);
    notifyListeners();
  }

  void setLanguage(AppLanguage l) {
    if (l == _language) return;
    _language = l;
    _prefs.setString(_kLanguage, l.code);
    notifyListeners();
  }
}
