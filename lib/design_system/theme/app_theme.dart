import 'package:flutter/material.dart';

import 'app_theme_config.dart';
import 'tokens/app_radius.dart';
import 'tokens/app_spacing.dart';
import 'tokens/app_typography.dart';

@immutable
class DigiMalaTheme extends ThemeExtension<DigiMalaTheme> {
  const DigiMalaTheme({
    required this.success,
    required this.warning,
    required this.spiritualSurface,
    required this.spacing,
    required this.radius,
  });

  final Color success;
  final Color warning;
  final Color spiritualSurface;
  final AppSpacing spacing;
  final AppRadius radius;

  @override
  DigiMalaTheme copyWith({
    Color? success,
    Color? warning,
    Color? spiritualSurface,
    AppSpacing? spacing,
    AppRadius? radius,
  }) {
    return DigiMalaTheme(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      spiritualSurface: spiritualSurface ?? this.spiritualSurface,
      spacing: spacing ?? this.spacing,
      radius: radius ?? this.radius,
    );
  }

  @override
  DigiMalaTheme lerp(ThemeExtension<DigiMalaTheme>? other, double t) {
    if (other is! DigiMalaTheme) {
      return this;
    }

    return DigiMalaTheme(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      spiritualSurface: Color.lerp(
        spiritualSurface,
        other.spiritualSurface,
        t,
      )!,
      spacing: spacing,
      radius: radius,
    );
  }
}

class AppTheme {
  const AppTheme._();

  static ThemeData light(AppThemeConfig config) {
    final scheme = ColorScheme.fromSeed(
      seedColor: config.primary,
      brightness: Brightness.light,
      primary: config.primary,
      secondary: config.secondary,
      tertiary: config.tertiary,
      surface: config.lightBackground,
    );
    return _themeData(scheme, config.lightBackground);
  }

  static ThemeData dark(AppThemeConfig config) {
    final scheme = ColorScheme.fromSeed(
      seedColor: config.primary,
      brightness: Brightness.dark,
      primary: config.primary,
      secondary: config.secondary,
      tertiary: config.tertiary,
      surface: config.darkBackground,
    );
    return _themeData(scheme, config.darkBackground);
  }

  static ThemeData _themeData(ColorScheme scheme, Color background) {
    final textTheme = AppTypography.textTheme(scheme);
    final isDark = scheme.brightness == Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLowest,
        elevation: isDark ? 0 : 1,
        shadowColor: scheme.shadow.withValues(alpha: 0.10),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.large),
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.5)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.medium),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        backgroundColor: scheme.surfaceContainerLowest,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.medium),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          visualDensity: VisualDensity.comfortable,
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.medium),
            ),
          ),
        ),
      ),
      extensions: [
        DigiMalaTheme(
          success: const Color(0xFF2E7D32),
          warning: const Color(0xFFB26A00),
          spiritualSurface: Color.alphaBlend(
            scheme.tertiary.withValues(alpha: isDark ? 0.12 : 0.09),
            scheme.surface,
          ),
          spacing: const AppSpacing(),
          radius: const AppRadius(),
        ),
      ],
    );
  }
}

extension DigiMalaThemeLookup on BuildContext {
  DigiMalaTheme get digiTheme => Theme.of(this).extension<DigiMalaTheme>()!;
}
