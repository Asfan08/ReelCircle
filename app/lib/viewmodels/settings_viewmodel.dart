import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App preferences: currently the light/dark/system theme choice.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel(this._prefs) : _themeMode = _read(_prefs);

  final SharedPreferences _prefs;
  ThemeMode _themeMode;
  static const _key = 'theme_mode';

  ThemeMode get themeMode => _themeMode;

  static ThemeMode _read(SharedPreferences prefs) =>
      ThemeMode.values.firstWhere((m) => m.name == prefs.getString(_key), orElse: () => ThemeMode.system);

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_key, mode.name);
  }
}
