import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/kawaii_theme.dart';

class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs) : _palette = KawaiiThemes.byId(_prefs.getString(_kTheme));

  static const _kTheme = 'settings.theme';
  final SharedPreferences _prefs;
  KawaiiPalette _palette;

  KawaiiPalette get palette => _palette;

  void setTheme(KawaiiPalette p) {
    if (p.id == _palette.id) return;
    _palette = p;
    _prefs.setString(_kTheme, p.id);
    notifyListeners();
  }
}
