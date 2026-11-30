import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemePreferences {
  static const String _themeKey = 'theme_mode';

  final SharedPreferencesAsync _preferences = SharedPreferencesAsync();

  Future<void> saveTheme(ThemeMode mode) async {
    await _preferences.setString(_themeKey, mode.name);
  }

  Future<ThemeMode> loadTheme() async {
    final String? savedTheme = await _preferences.getString(_themeKey);

    switch (savedTheme) {
      case 'light':
        return ThemeMode.light;

      case 'dark':
        return ThemeMode.dark;

      case 'system':
        return ThemeMode.system;

      default:
        return ThemeMode.system;
    }
  }
}
