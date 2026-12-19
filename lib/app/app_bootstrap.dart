import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/preferences/app_preferences.dart';
import '../design_system/theme/theme_storage.dart';
import 'app.dart';

Future<void> bootstrapDigiMalaApp() async {
  final preferences = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        appPreferencesProvider.overrideWithValue(AppPreferences(preferences)),
        themeStorageProvider.overrideWithValue(ThemeStorage(preferences)),
      ],
      child: const DigiMalaApp(),
    ),
  );
}
