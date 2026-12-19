import 'package:flutter/material.dart';

import 'app_theme_config.dart';

class ThemePresets {
  const ThemePresets._();

  static const defaultTheme = AppThemeConfig(
    presetName: 'Saffron',
    themeMode: ThemeMode.system,
    primary: Color(0xFFE07A1F),
    secondary: Color(0xFF7B1E2B),
    tertiary: Color(0xFFC89221),
    lightBackground: Color(0xFFFFF8ED),
    darkBackground: Color(0xFF1F1611),
  );

  static const presets = <AppThemeConfig>[
    defaultTheme,
    AppThemeConfig(
      presetName: 'Maroon',
      themeMode: ThemeMode.system,
      primary: Color(0xFF8F2432),
      secondary: Color(0xFFD59A2B),
      tertiary: Color(0xFF5B2A1E),
      lightBackground: Color(0xFFFFF6F1),
      darkBackground: Color(0xFF201114),
    ),
    AppThemeConfig(
      presetName: 'Lotus',
      themeMode: ThemeMode.system,
      primary: Color(0xFFC25C8A),
      secondary: Color(0xFF8E5EA2),
      tertiary: Color(0xFFD18A43),
      lightBackground: Color(0xFFFFF6FA),
      darkBackground: Color(0xFF21141B),
    ),
    AppThemeConfig(
      presetName: 'Forest',
      themeMode: ThemeMode.system,
      primary: Color(0xFF3F7D4D),
      secondary: Color(0xFF946D1F),
      tertiary: Color(0xFF2B7A78),
      lightBackground: Color(0xFFF3FAF1),
      darkBackground: Color(0xFF111D16),
    ),
    AppThemeConfig(
      presetName: 'Royal Blue',
      themeMode: ThemeMode.system,
      primary: Color(0xFF2358A8),
      secondary: Color(0xFFE1A22F),
      tertiary: Color(0xFF5F6CCF),
      lightBackground: Color(0xFFF3F7FF),
      darkBackground: Color(0xFF101827),
    ),
    AppThemeConfig(
      presetName: 'Violet',
      themeMode: ThemeMode.system,
      primary: Color(0xFF7A4CC2),
      secondary: Color(0xFFC28532),
      tertiary: Color(0xFF5B7C99),
      lightBackground: Color(0xFFF9F5FF),
      darkBackground: Color(0xFF181322),
    ),
  ];
}
