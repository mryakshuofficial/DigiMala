import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notification_models.dart';

/// Local persistence for the single, device-level notification preferences.
class NotificationPreferencesRepository {
  NotificationPreferencesRepository(this._preferences);

  static const _key = 'digimala.notifications.preferences.v1';

  final SharedPreferences _preferences;

  NotificationPreferences load() {
    final raw = _preferences.getString(_key);
    if (raw == null) return const NotificationPreferences();
    try {
      return NotificationPreferences.fromJson(
        jsonDecode(raw) as Map<String, Object?>,
      );
    } on Object {
      return const NotificationPreferences();
    }
  }

  Future<void> save(NotificationPreferences preferences) =>
      _preferences.setString(_key, jsonEncode(preferences.toJson()));
}
