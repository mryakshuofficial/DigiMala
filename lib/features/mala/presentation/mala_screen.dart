import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/theme/theme_controller.dart';
import '../../../l10n/localization_extensions.dart';
import '../../fingerprint_mala/fingerprint_mala_service.dart';
import '../../workspace/presentation/widgets/session_mode_selector.dart';
import '../../workspace/providers/mala_session_context_controller.dart';
import '../domain/jap_models.dart';
import '../providers/mala_controller.dart';
import '../services/mala_tts_service.dart';
import '../services/mala_haptics_service.dart';
import 'jap_sheets.dart';

class MalaScreen extends ConsumerStatefulWidget {
  const MalaScreen({super.key});

  @override
  ConsumerState<MalaScreen> createState() => _MalaScreenState();
}

class _MalaScreenState extends ConsumerState<MalaScreen>
    with WidgetsBindingObserver {
  var _completionSheetOpen = false;
  var _voiceWarningShown = false;
  late final MalaTtsService _ttsService;
  late final FingerprintMalaService _fingerprintMalaService;
  StreamSubscription<String>? _fingerprintGestureSub;
  DateTime? _lastFingerprintCountAt;

  @override
  void initState() {
    super.initState();
    _ttsService = ref.read(malaTtsServiceProvider);
    _fingerprintMalaService = ref.read(fingerprintMalaServiceProvider);
    WidgetsBinding.instance.addObserver(this);
    _fingerprintGestureSub = _fingerprintMalaService.gestures.listen(
      _handleFingerprintGesture,
    );
  }

  @override
  void dispose() {
    unawaited(_ttsService.stop());
    unawaited(_fingerprintGestureSub?.cancel());
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      ref.read(malaControllerProvider.notifier).persistNow();
      unawaited(ref.read(malaTtsServiceProvider).stop());
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(malaControllerProvider);
    final reducedMotion = ref.watch(themeControllerProvider).reducedMotion;

    if (session.completionPending && !_completionSheetOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_completionSheetOpen) {
          _showCompletionSheet(context);
        }
      });
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        _MalaTopBar(session: session, onSelectMantra: _showMantraSelector),
        const SizedBox(height: 8),
        const SessionModeSelector(),
        const SizedBox(height: 8),
        RepaintBoundary(
          child: MalaCounterView(
            session: session,
            reducedMotion: reducedMotion,
            onCount: _countBead,
          ),
        ),
        const SizedBox(height: 14),
        MalaControls(
          session: session,
          onPauseResume: () {
            if (!session.isPaused) {
              unawaited(ref.read(malaTtsServiceProvider).stop());
            }
            ref.read(malaControllerProvider.notifier).togglePause();
          },
          onReset: () => _showResetSheet(context),
          onEnd: () => _showEndSheet(context),
          onSoundChanged: (value) {
            ref.read(malaControllerProvider.notifier).setSoundEnabled(value);
            if (!value) unawaited(ref.read(malaTtsServiceProvider).stop());
          },
          onVoiceChanged: (value) {
            ref.read(malaControllerProvider.notifier).setVoiceEnabled(value);
            if (!value) unawaited(ref.read(malaTtsServiceProvider).stop());
          },
          onVibrationChanged: (value) => ref
              .read(malaControllerProvider.notifier)
              .setVibrationEnabled(value),
        ),
        const SizedBox(height: 14),
        MalaSessionSummary(session: session),
      ],
    );
  }

  void _handleFingerprintGesture(String gesture) {
    if (gesture != 'swipe_down') return;
    final settings = ref.read(fingerprintMalaSettingsProvider);
    if (!settings.enabled) return;
    final now = DateTime.now();
    final previous = _lastFingerprintCountAt;
    if (previous != null && now.difference(previous).inMilliseconds < 280) {
      return;
    }
    _lastFingerprintCountAt = now;
    _countBead(fromFingerprint: true);
  }

  void _countBead({bool fromFingerprint = false}) {
    final before = ref.read(malaControllerProvider);
    ref.read(malaControllerProvider.notifier).countBead();
    final after = ref.read(malaControllerProvider);
    if (after.totalJap == before.totalJap) {
      return;
    }
    final fingerprintVibrationEnabled =
        !fromFingerprint ||
        ref.read(fingerprintMalaSettingsProvider).vibrationEnabled;
    if (after.vibrationEnabled && fingerprintVibrationEnabled) {
      if (after.completionPending) {
        unawaited(MalaHapticsService.medium());
      } else {
        unawaited(MalaHapticsService.light());
      }
    }
    if (after.soundEnabled) {
      SystemSound.play(SystemSoundType.click);
    }
    final jap = after.selectedJap;
    if (after.soundEnabled &&
        jap.voiceEnabled &&
        jap.speakInterval.shouldSpeak(
          after.currentBead,
          after.completionPending,
        )) {
      unawaited(_speak(jap));
    }
  }

  Future<void> _speak(JapDefinition jap) async {
    final available = await ref.read(malaTtsServiceProvider).speakLatest(jap);
    if (!available && mounted && !_voiceWarningShown) {
      _voiceWarningShown = true;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.voiceUnavailable)));
    }
  }

  Future<void> _showResetSheet(BuildContext context) async {
    final l10n = context.l10n;
    final shouldReset = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.resetMala,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      key: const ValueKey('confirmResetMala'),
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(l10n.reset),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (shouldReset == true) {
      ref.read(malaSessionContextProvider.notifier).completeSession();
      ref.read(malaControllerProvider.notifier).resetSession();
    }
  }

  Future<void> _showEndSheet(BuildContext context) async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.l10n.endSessionQuestion,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(context.l10n.cancel),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      child: Text(context.l10n.end),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true) {
      await ref.read(malaTtsServiceProvider).stop();
      ref.read(malaSessionContextProvider.notifier).completeSession();
      ref.read(malaControllerProvider.notifier).resetSession();
    }
  }

  Future<void> _showCompletionSheet(BuildContext context) async {
    _completionSheetOpen = true;
    ref.read(malaSessionContextProvider.notifier).completeSession();
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      builder: (context) {
        final session = ref.read(malaControllerProvider);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.primaryContainer,
                  child: Icon(
                    Icons.check_rounded,
                    color: Theme.of(context).colorScheme.onPrimaryContainer,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.malaComplete,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text('${session.completedMalas} ${l10n.malas}'),
                const SizedBox(height: 16),
                FilledButton(
                  key: const ValueKey('continueMalaCompletion'),
                  onPressed: () {
                    ref
                        .read(malaControllerProvider.notifier)
                        .continueAfterCompletion();
                    Navigator.of(context).pop();
                  },
                  child: Text(l10n.continueLabel),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (mounted) {
      setState(() => _completionSheetOpen = false);
    }
  }

  Future<void> _showMantraSelector() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => const JapLibrarySheet(),
    );
  }
}

class _MalaTopBar extends StatelessWidget {
  const _MalaTopBar({required this.session, required this.onSelectMantra});

  final MalaSessionState session;
  final VoidCallback onSelectMantra;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.mala, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text(
                session.selectedJap.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge,
              ),
            ],
          ),
        ),
        ActionChip(
          avatar: const Icon(Icons.tune_rounded),
          label: Text(l10n.mantra),
          onPressed: onSelectMantra,
        ),
      ],
    );
  }
}

class MalaCounterView extends StatefulWidget {
  const MalaCounterView({
    required this.session,
    required this.reducedMotion,
    required this.onCount,
    super.key,
  });

  final MalaSessionState session;
  final bool reducedMotion;
  final VoidCallback onCount;

  @override
  State<MalaCounterView> createState() => _MalaCounterViewState();
}

class _MalaCounterViewState extends State<MalaCounterView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
      reverseDuration: const Duration(milliseconds: 120),
      lowerBound: 0.96,
      upperBound: 1,
      value: 1,
    );
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final disabled =
        widget.session.isPaused || widget.session.completionPending;
    final child = Semantics(
      button: true,
      label: l10n.currentCount,
      value:
          '${widget.session.currentBead} ${l10n.ofText} ${widget.session.beadTarget}',
      onTap: disabled ? null : widget.onCount,
      child: GestureDetector(
        key: const ValueKey('malaTapArea'),
        behavior: HitTestBehavior.opaque,
        onTap: disabled ? null : _countWithFeedback,
        onVerticalDragEnd: disabled
            ? null
            : (details) {
                final velocity = details.primaryVelocity ?? 0;
                if (velocity < -360) {
                  _countWithFeedback();
                }
              },
        child: SizedBox(
          height: 330,
          child: CustomPaint(
            painter: MalaPainter(
              currentBead: widget.session.currentBead,
              beadTarget: widget.session.beadTarget,
              completedColor: theme.colorScheme.primary,
              activeColor: theme.colorScheme.tertiary,
              pendingColor: theme.colorScheme.outlineVariant,
              guruColor: theme.colorScheme.secondary,
              lineColor: theme.colorScheme.surfaceContainerHighest,
              paused: widget.session.isPaused,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    widget.session.isPaused
                        ? Icons.pause_rounded
                        : Icons.touch_app_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.session.currentBead}',
                    style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('${l10n.ofText} ${widget.session.beadTarget}'),
                  const SizedBox(height: 6),
                  Text(
                    widget.session.isPaused ? l10n.paused : l10n.tap,
                    style: theme.textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.reducedMotion) {
      return child;
    }
    return ScaleTransition(scale: _pressController, child: child);
  }

  void _countWithFeedback() {
    widget.onCount();
    if (!widget.reducedMotion) {
      _pressController
        ..value = 0.96
        ..forward();
    }
  }
}

class MalaPainter extends CustomPainter {
  MalaPainter({
    required this.currentBead,
    required this.beadTarget,
    required this.completedColor,
    required this.activeColor,
    required this.pendingColor,
    required this.guruColor,
    required this.lineColor,
    required this.paused,
  });

  final int currentBead;
  final int beadTarget;
  final Color completedColor;
  final Color activeColor;
  final Color pendingColor;
  final Color guruColor;
  final Color lineColor;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) * 0.39;
    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, linePaint);

    for (var index = 0; index < beadTarget; index++) {
      final angle = (math.pi * 2 * index / beadTarget) - math.pi / 2;
      final beadCenter = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final beadNumber = index + 1;
      final isGuru = index == 0;
      final isActive = currentBead > 0 && beadNumber == currentBead;
      final isDone = beadNumber <= currentBead;
      final paint = Paint()
        ..color = paused
            ? pendingColor
            : isGuru
            ? guruColor
            : isActive
            ? activeColor
            : isDone
            ? completedColor
            : pendingColor.withValues(alpha: 0.55);
      final beadRadius = isGuru
          ? 7.2
          : isActive
          ? 5.4
          : 3.6;
      canvas.drawCircle(beadCenter, beadRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant MalaPainter oldDelegate) {
    return oldDelegate.currentBead != currentBead ||
        oldDelegate.beadTarget != beadTarget ||
        oldDelegate.completedColor != completedColor ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.pendingColor != pendingColor ||
        oldDelegate.guruColor != guruColor ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.paused != paused;
  }
}

class MalaControls extends StatelessWidget {
  const MalaControls({
    required this.session,
    required this.onPauseResume,
    required this.onReset,
    required this.onEnd,
    required this.onSoundChanged,
    required this.onVoiceChanged,
    required this.onVibrationChanged,
    super.key,
  });

  final MalaSessionState session;
  final VoidCallback onPauseResume;
  final VoidCallback onReset;
  final VoidCallback onEnd;
  final ValueChanged<bool> onSoundChanged;
  final ValueChanged<bool> onVoiceChanged;
  final ValueChanged<bool> onVibrationChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    key: const ValueKey('pauseResumeMala'),
                    onPressed: onPauseResume,
                    icon: Icon(
                      session.isPaused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                    ),
                    label: Text(session.isPaused ? l10n.resume : l10n.pause),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  key: const ValueKey('resetMalaButton'),
                  tooltip: l10n.reset,
                  onPressed: onReset,
                  icon: const Icon(Icons.restart_alt_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                FilterChip(
                  key: const ValueKey('soundToggle'),
                  avatar: const Icon(Icons.volume_up_rounded),
                  label: Text(l10n.sound),
                  selected: session.soundEnabled,
                  onSelected: onSoundChanged,
                ),
                FilterChip(
                  key: const ValueKey('voiceToggle'),
                  avatar: const Icon(Icons.record_voice_over_rounded),
                  label: Text(l10n.voice),
                  selected: session.selectedJap.voiceEnabled,
                  onSelected: onVoiceChanged,
                ),
                FilterChip(
                  key: const ValueKey('vibrationToggle'),
                  avatar: const Icon(Icons.vibration_rounded),
                  label: Text(l10n.vibration),
                  selected: session.vibrationEnabled,
                  onSelected: onVibrationChanged,
                ),
              ],
            ),
            TextButton.icon(
              key: const ValueKey('endMalaSession'),
              onPressed: onEnd,
              icon: const Icon(Icons.stop_circle_outlined),
              label: Text(l10n.endSession),
            ),
          ],
        ),
      ),
    );
  }
}

class MalaSessionSummary extends StatefulWidget {
  const MalaSessionSummary({required this.session, super.key});

  final MalaSessionState session;

  @override
  State<MalaSessionSummary> createState() => _MalaSessionSummaryState();
}

class _MalaSessionSummaryState extends State<MalaSessionSummary> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant MalaSessionSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session.isPaused != widget.session.isPaused) {
      _syncTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mantra = _mantraLabel(
      context,
      widget.session,
      widget.session.selectedMantra,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _SummaryChip(
              icon: Icons.all_inclusive_rounded,
              label: l10n.malas,
              value: '${widget.session.completedMalas}',
            ),
            _SummaryChip(
              icon: Icons.touch_app_rounded,
              label: l10n.totalJap,
              value: '${widget.session.totalJap}',
            ),
            _SummaryChip(
              icon: Icons.schedule_rounded,
              label: l10n.duration,
              value: _formatDuration(widget.session.activeDuration()),
            ),
            _SummaryChip(
              icon: Icons.spa_rounded,
              label: l10n.mantra,
              value: mantra,
            ),
          ],
        ),
      ),
    );
  }

  void _syncTimer() {
    _timer?.cancel();
    if (!widget.session.isPaused) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {});
        }
      });
    }
  }
}

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text('$value $label', overflow: TextOverflow.ellipsis),
      visualDensity: VisualDensity.compact,
    );
  }
}

String _mantraLabel(
  BuildContext context,
  MalaSessionState session,
  MalaMantra mantra,
) {
  final l10n = context.l10n;
  return switch (mantra) {
    MalaMantra.ramNaam => l10n.ramNaam,
    MalaMantra.omNamahShivaya => l10n.omNamahShivaya,
    MalaMantra.gayatri => l10n.gayatriMantra,
    MalaMantra.hareKrishna => l10n.hareKrishna,
    MalaMantra.custom =>
      session.customMantraName == 'Custom Jap'
          ? l10n.customJap
          : session.customMantraName,
  };
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
  final hours = duration.inHours;
  if (hours > 0) {
    return '$hours:$minutes:$seconds';
  }
  return '$minutes:$seconds';
}
