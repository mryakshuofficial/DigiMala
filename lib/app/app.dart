import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../design_system/theme/app_theme.dart';
import '../design_system/theme/theme_controller.dart';
import '../features/auth/providers/auth_controller.dart';
import '../features/settings/providers/advanced_settings_controller.dart';
import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';
import 'locale_controller.dart';

class DigiMalaApp extends ConsumerStatefulWidget {
  const DigiMalaApp({super.key});

  @override
  ConsumerState<DigiMalaApp> createState() => _DigiMalaAppState();
}

class _DigiMalaAppState extends ConsumerState<DigiMalaApp> {
  static const _deepLinkChannel = MethodChannel(
    'app.digimala.mobile/deep_link',
  );

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _deepLinkChannel.setMethodCallHandler((call) async {
        if (call.method == 'onLink' && call.arguments is String) {
          await _handleDeepLink(call.arguments as String);
        }
      });
      unawaited(_checkInitialDeepLink());
    }
  }

  Future<void> _checkInitialDeepLink() async {
    try {
      final link = await _deepLinkChannel.invokeMethod<String>(
        'getInitialLink',
      );
      if (link != null && link.isNotEmpty) {
        await _handleDeepLink(link);
      }
    } on MissingPluginException {
      // Safe in widget tests / non-Android platforms.
    } on Object {
      // Ignore transient platform startup errors.
    }
  }

  Future<void> _handleDeepLink(String raw) async {
    final uri = Uri.tryParse(raw.trim());
    if (uri == null || uri.scheme != 'digimala') return;
    final res = await ref
        .read(authControllerProvider.notifier)
        .handleAuthDeepLink(uri);
    if (!mounted || !res.authenticated) return;
    final router = ref.read(appRouterProvider);
    router.go(res.isRecovery ? '/auth/new-password' : '/auth/success');
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);
    final themeConfig = ref.watch(themeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final settings = ref.watch(advancedSettingsControllerProvider);

    return MaterialApp.router(
      title: 'DigiMala',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: AppTheme.light(themeConfig),
      darkTheme: AppTheme.dark(themeConfig),
      themeMode: themeConfig.themeMode,
      themeAnimationDuration: themeConfig.reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 250),
      themeAnimationCurve: Curves.easeInOutCubic,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final scaled = media.textScaler
            .scale(settings.textScale)
            .clamp(0.85, 1.35);
        return MediaQuery(
          data: media.copyWith(textScaler: TextScaler.linear(scaled)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
    );
  }
}
