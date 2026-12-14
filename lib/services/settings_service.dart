import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/l10n.dart';
import '../theme/kawaii_theme.dart';

class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs)
    : _palette = KawaiiThemes.byId(_prefs.getString(_kTheme)),
      _language = AppLanguage.byCode(_prefs.getString(_kLanguage)),
      _spotifyClientId = _prefs.getString(_kSpotifyId) ?? '';

  static const _kTheme = 'settings.theme';
  static const _kLanguage = 'settings.language';
  static const _kSpotifyId = 'settings.spotifyClientId';
  String _spotifyClientId;

  /// O Client ID guardado (para quem não tem o SettingsService por perto).
  static String spotifyClientIdIn(SharedPreferences prefs) =>
      prefs.getString(_kSpotifyId) ?? '';

  /// O Client ID do app cadastrado no painel do Spotify (vazio: o padrão).
  String get spotifyClientId => _spotifyClientId;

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
