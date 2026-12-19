import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme_config.dart';
import 'theme_presets.dart';

final themeStorageProvider = Provider<ThemeStorage>((ref) {
  throw StateError('ThemeStorage must be provided during app bootstrap.');
});

class ThemeStorage {
  ThemeStorage(this._preferences);

  static const _themeKey = 'digimala.theme.config';

  final SharedPreferences _preferences;

  AppThemeConfig load() {
    final rawValue = _preferences.getString(_themeKey);
    if (rawValue == null) {
      return ThemePresets.defaultTheme;
    }

    try {
      final decoded = jsonDecode(rawValue) as Map<String, Object?>;
      return AppThemeConfig.fromJson(decoded);
    } on FormatException {
      return ThemePresets.defaultTheme;
    } on TypeError {
      return ThemePresets.defaultTheme;
    }
  }

  Future<void> save(AppThemeConfig config) async {
    await _preferences.setString(_themeKey, jsonEncode(config.toJson()));
  }
}
