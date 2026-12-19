import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferences/app_preferences.dart';
import '../domain/advanced_settings_models.dart';

final advancedSettingsRepositoryProvider = Provider<AdvancedSettingsRepository>(
  (ref) => AdvancedSettingsRepository(ref.watch(sharedPreferencesProvider)),
);

class AdvancedSettingsRepository {
  AdvancedSettingsRepository(this._preferences);

  static const _key = 'digimala.advanced_settings.v1';

  final SharedPreferences _preferences;

  AdvancedSettingsState load() {
    final raw = _preferences.getString(_key);
    if (raw == null) return const AdvancedSettingsState();
    try {
      return AdvancedSettingsState.fromJson(
        jsonDecode(raw) as Map<String, Object?>,
      );
    } on Object {
      return const AdvancedSettingsState();
    }
  }

  Future<void> save(AdvancedSettingsState state) =>
      _preferences.setString(_key, jsonEncode(state.toJson()));

  Future<void> resetPreferences() => save(const AdvancedSettingsState());
}
