import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw StateError('SharedPreferences must be provided during app bootstrap.');
});

final appPreferencesProvider = Provider<AppPreferences>((ref) {
  throw StateError('AppPreferences must be provided during app bootstrap.');
});

class AppPreferences {
  AppPreferences(this._preferences);

  static const selectedLocaleKey = 'digimala.app.selected_locale.v1';
  static const onboardingCompletedKey = 'digimala.app.onboarding_completed.v1';

  static const supportedLocales = [Locale('en'), Locale('hi'), Locale('gu')];

  final SharedPreferences _preferences;

  Locale? loadSavedLocale() {
    final code = _preferences.getString(selectedLocaleKey);
    if (code == null) {
      return null;
    }
    return _localeForCode(code);
  }

  Locale resolveInitialLocale(List<Locale> deviceLocales) {
    return loadSavedLocale() ?? resolveDeviceLocale(deviceLocales);
  }

  Locale resolveDeviceLocale(List<Locale> deviceLocales) {
    for (final locale in deviceLocales) {
      final supported = _localeForCode(locale.languageCode);
      if (supported != null) {
        return supported;
      }
    }
    return const Locale('en');
  }

  Future<void> saveLocale(Locale locale) async {
    final supported = _localeForCode(locale.languageCode) ?? const Locale('en');
    await _preferences.setString(selectedLocaleKey, supported.languageCode);
  }

  bool isOnboardingCompleted() {
    return _preferences.getBool(onboardingCompletedKey) ?? false;
  }

  Future<void> setOnboardingCompleted(bool value) async {
    await _preferences.setBool(onboardingCompletedKey, value);
  }

  Locale? _localeForCode(String code) {
    return switch (code) {
      'en' => const Locale('en'),
      'hi' => const Locale('hi'),
      'gu' => const Locale('gu'),
      _ => null,
    };
  }
}
