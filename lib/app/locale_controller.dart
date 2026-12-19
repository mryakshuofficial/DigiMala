import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/preferences/app_preferences.dart';

final localeControllerProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final preferences = ref.watch(appPreferencesProvider);
    return preferences.resolveInitialLocale(
      PlatformDispatcher.instance.locales,
    );
  }

  Future<void> selectLocale(Locale locale) async {
    final preferences = ref.read(appPreferencesProvider);
    await preferences.saveLocale(locale);
    state = preferences.resolveInitialLocale([locale]);
  }
}
