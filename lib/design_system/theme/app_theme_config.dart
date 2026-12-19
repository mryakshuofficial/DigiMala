import 'package:flutter/material.dart';

@immutable
class AppThemeConfig {
  const AppThemeConfig({
    required this.presetName,
    required this.themeMode,
    required this.primary,
    required this.secondary,
    required this.tertiary,
    required this.lightBackground,
    required this.darkBackground,
    this.customSeedColor,
    this.reducedMotion = false,
  });

  final String presetName;
  final ThemeMode themeMode;
  final Color primary;
  final Color secondary;
  final Color tertiary;
  final Color lightBackground;
  final Color darkBackground;
  final Color? customSeedColor;
  final bool reducedMotion;

  AppThemeConfig copyWith({
    String? presetName,
    ThemeMode? themeMode,
    Color? primary,
    Color? secondary,
    Color? tertiary,
    Color? lightBackground,
    Color? darkBackground,
    Color? customSeedColor,
    bool clearCustomSeedColor = false,
    bool? reducedMotion,
  }) {
    return AppThemeConfig(
      presetName: presetName ?? this.presetName,
      themeMode: themeMode ?? this.themeMode,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      tertiary: tertiary ?? this.tertiary,
      lightBackground: lightBackground ?? this.lightBackground,
      darkBackground: darkBackground ?? this.darkBackground,
      customSeedColor: clearCustomSeedColor
          ? null
          : customSeedColor ?? this.customSeedColor,
      reducedMotion: reducedMotion ?? this.reducedMotion,
    );
  }

  Map<String, Object> toJson() {
    return {
      'presetName': presetName,
      'themeMode': themeMode.name,
      'primary': primary.toARGB32(),
      'secondary': secondary.toARGB32(),
      'tertiary': tertiary.toARGB32(),
      'lightBackground': lightBackground.toARGB32(),
      'darkBackground': darkBackground.toARGB32(),
      if (customSeedColor != null)
        'customSeedColor': customSeedColor!.toARGB32(),
      'reducedMotion': reducedMotion,
    };
  }

  factory AppThemeConfig.fromJson(Map<String, Object?> json) {
    return AppThemeConfig(
      presetName: json['presetName'] as String? ?? 'Saffron',
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      primary: _decodeColor(json['primary'], const Color(0xFFE07A1F)),
      secondary: _decodeColor(json['secondary'], const Color(0xFF7B1E2B)),
      tertiary: _decodeColor(json['tertiary'], const Color(0xFFC89221)),
      lightBackground: _decodeColor(
        json['lightBackground'],
        const Color(0xFFFFF8ED),
      ),
      darkBackground: _decodeColor(
        json['darkBackground'],
        const Color(0xFF1F1611),
      ),
      customSeedColor: _decodeNullableColor(json['customSeedColor']),
      reducedMotion: json['reducedMotion'] as bool? ?? false,
    );
  }

  static Color _decodeColor(Object? value, Color fallback) {
    if (value is int) {
      return Color(value);
    }
    return fallback;
  }

  static Color? _decodeNullableColor(Object? value) {
    if (value is int) {
      return Color(value);
    }
    return null;
  }
}
