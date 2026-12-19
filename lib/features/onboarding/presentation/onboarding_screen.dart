import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/startup_controller.dart';
import '../../../l10n/localization_extensions.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({this.returnToSettings = false, super.key});

  final bool returnToSettings;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  var _page = 0;
  var _completing = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = _pages(context);
    final l10n = context.l10n;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        if (_page > 0) {
          _goBack();
        } else if (widget.returnToSettings) {
          context.go('/settings');
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(
                  children: [
                    if (_page > 0)
                      IconButton(
                        tooltip: l10n.back,
                        onPressed: _goBack,
                        icon: const Icon(Icons.arrow_back_rounded),
                      )
                    else
                      const SizedBox(width: 48),
                    const Spacer(),
                    TextButton(
                      onPressed: _complete,
                      child: Text(
                        widget.returnToSettings ? l10n.done : l10n.skip,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView.builder(
                  key: const ValueKey('onboardingPageView'),
                  controller: _pageController,
                  itemCount: pages.length,
                  onPageChanged: (index) => setState(() => _page = index),
                  itemBuilder: (context, index) {
                    return _OnboardingPageView(
                      key: const ValueKey('onboardingPage'),
                      data: pages[index],
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                child: Row(
                  children: [
                    _ProgressDots(count: pages.length, index: _page),
                    const Spacer(),
                    FilledButton(
                      onPressed: _completing
                          ? null
                          : _page == pages.length - 1
                          ? _complete
                          : _goNext,
                      child: Text(
                        _page == pages.length - 1 ? l10n.done : l10n.next,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<_OnboardingPageData> _pages(BuildContext context) {
    final l10n = context.l10n;
    return [
      _OnboardingPageData(
        title: l10n.onboardingStartTitle,
        body: l10n.onboardingStartBody,
        visual: const _MalaOnboardingVisual(),
      ),
      _OnboardingPageData(
        title: l10n.onboardingHabitTitle,
        body: l10n.onboardingHabitBody,
        visual: const _ProgressOnboardingVisual(),
      ),
      _OnboardingPageData(
        title: l10n.onboardingTogetherTitle,
        body: l10n.onboardingTogetherBody,
        visual: const _TogetherOnboardingVisual(),
      ),
    ];
  }

  void _goNext() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  void _goBack() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _complete() async {
    if (_completing) {
      return;
    }
    setState(() => _completing = true);
    if (!widget.returnToSettings) {
      await ref.read(startupControllerProvider.notifier).completeOnboarding();
    }
    if (!mounted) {
      return;
    }
    context.go(widget.returnToSettings ? '/settings' : '/auth');
  }
}

class _OnboardingPageData {
  const _OnboardingPageData({
    required this.title,
    required this.body,
    required this.visual,
  });

  final String title;
  final String body;
  final Widget visual;
}

class _OnboardingPageView extends StatelessWidget {
  const _OnboardingPageView({required this.data, super.key});

  final _OnboardingPageData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(28, 8, 28, 16),
      children: [
        SizedBox(height: 280, child: Center(child: data.visual)),
        const SizedBox(height: 28),
        Text(
          data.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 10),
        Text(
          data.body,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge,
        ),
      ],
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: '${index + 1} of $count',
      child: Row(
        children: [
          for (var dot = 0; dot < count; dot++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: dot == index ? 28 : 10,
              height: 10,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: dot == index ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      ),
    );
  }
}

class _MalaOnboardingVisual extends StatelessWidget {
  const _MalaOnboardingVisual();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return CustomPaint(
      size: const Size(220, 220),
      painter: _MalaVisualPainter(scheme),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
          child: const Text('0 / 108'),
        ),
      ),
    );
  }
}

class _MalaVisualPainter extends CustomPainter {
  _MalaVisualPainter(this.scheme);

  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.38;
    final beadPaint = Paint()..color = scheme.primary;
    for (var index = 0; index < 24; index++) {
      final angle = math.pi * 2 * index / 24;
      canvas.drawCircle(
        Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        ),
        index == 0 ? 8 : 6,
        beadPaint,
      );
    }
    final tapPaint = Paint()..color = scheme.tertiary;
    canvas.drawCircle(
      center.translate(radius * 0.7, radius * 0.7),
      16,
      tapPaint,
    );
    canvas.drawCircle(
      center.translate(radius * 0.7, radius * 0.7),
      28,
      tapPaint..color = scheme.tertiary.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _MalaVisualPainter oldDelegate) {
    return oldDelegate.scheme != scheme;
  }
}

class _ProgressOnboardingVisual extends StatelessWidget {
  const _ProgressOnboardingVisual();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CircularProgressIndicator(
                value: 0.68,
                strokeWidth: 14,
                strokeCap: StrokeCap.round,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
              Center(
                child: Icon(
                  Icons.local_fire_department_rounded,
                  color: scheme.primary,
                  size: 48,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < 7; index++)
              Container(
                width: 18,
                height: 18,
                margin: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index < 5 ? scheme.primary : scheme.outlineVariant,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TogetherOnboardingVisual extends StatelessWidget {
  const _TogetherOnboardingVisual();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 230,
      height: 230,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final alignment in const [
            Alignment.topCenter,
            Alignment.centerLeft,
            Alignment.centerRight,
            Alignment.bottomCenter,
          ])
            Align(
              alignment: alignment,
              child: CircleAvatar(
                radius: 22,
                backgroundColor: scheme.secondaryContainer,
                child: Icon(
                  Icons.person_rounded,
                  color: scheme.onSecondaryContainer,
                ),
              ),
            ),
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              color: scheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.temple_hindu_rounded,
              color: scheme.onPrimaryContainer,
              size: 48,
            ),
          ),
        ],
      ),
    );
  }
}
