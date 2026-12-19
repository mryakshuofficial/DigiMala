import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_theme_config.dart';
import 'theme_presets.dart';
import 'theme_storage.dart';

final themeControllerProvider =
    NotifierProvider<ThemeController, AppThemeConfig>(ThemeController.new);

class ThemeController extends Notifier<AppThemeConfig> {
  @override
  AppThemeConfig build() {
    return ref.watch(themeStorageProvider).load();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    await _set(state.copyWith(themeMode: mode));
  }

  Future<void> applyPreset(AppThemeConfig preset) async {
    await _set(
      preset.copyWith(
        themeMode: state.themeMode,
        reducedMotion: state.reducedMotion,
        clearCustomSeedColor: true,
      ),
    );
  }

  Future<void> setPrimary(Color color) async {
    await _set(
      state.copyWith(
        primary: color,
        presetName: 'Custom',
        customSeedColor: color,
      ),
    );
  }

  Future<void> setReducedMotion(bool value) async {
    await _set(state.copyWith(reducedMotion: value));
  }

  Future<void> reset() async {
    await _set(ThemePresets.defaultTheme);
  }

  Future<void> _set(AppThemeConfig config) async {
    state = config;
    await ref.read(themeStorageProvider).save(config);
  }
}
