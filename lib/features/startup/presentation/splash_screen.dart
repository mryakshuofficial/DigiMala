import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/startup_controller.dart';
import '../../../design_system/theme/theme_controller.dart';
import '../../../design_system/widgets/digimala_mark.dart';
import '../../../features/auth/providers/auth_controller.dart';
import '../../../l10n/localization_extensions.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _scale = Tween<double>(
      begin: 0.96,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final reducedMotion = ref.read(themeControllerProvider).reducedMotion;
      if (reducedMotion) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
      _timer = Timer(
        reducedMotion
            ? const Duration(milliseconds: 250)
            : const Duration(milliseconds: 1050),
        _routeAfterStartup,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _routeAfterStartup() {
    if (!mounted) {
      return;
    }
    final startup = ref.read(startupControllerProvider);
    switch (startup.status) {
      case StartupStatus.firstLaunch:
        context.go('/language');
      case StartupStatus.returningUser:
        final session = ref.read(authControllerProvider).session;
        context.go(session.canOpenMainApp ? '/home' : '/auth');
      case StartupStatus.initializing:
        _timer = Timer(const Duration(milliseconds: 120), _routeAfterStartup);
      case StartupStatus.failure:
        setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final startup = ref.watch(startupControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: startup.status == StartupStatus.failure
                ? _StartupFailure(onRetry: _routeAfterStartup)
                : FadeTransition(
                    opacity: _fade,
                    child: ScaleTransition(
                      scale: _scale,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MorphingDigiMalaMark(
                            size: 96,
                            animate: !ref
                                .watch(themeControllerProvider)
                                .reducedMotion,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            context.l10n.appName,
                            style: theme.textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            context.l10n.splashLoading,
                            style: theme.textTheme.labelLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _StartupFailure extends StatelessWidget {
  const _StartupFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.refresh_rounded, size: 48),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onRetry,
          child: Text(context.l10n.continueLabel),
        ),
      ],
    );
  }
}
