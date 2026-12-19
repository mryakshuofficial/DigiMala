import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/localization_extensions.dart';
import 'fingerprint_mala_service.dart';

class FingerprintMalaScreen extends ConsumerWidget {
  const FingerprintMalaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final service = ref.watch(fingerprintMalaServiceProvider);
    final settings = ref.watch(fingerprintMalaSettingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.fingerprintMala)),
      body: FutureBuilder<FingerprintMalaCapability>(
        future: service.capability(),
        builder: (context, snapshot) {
          final capability = snapshot.data;
          final supported = capability?.supported ?? false;
          final accessRequired = capability?.requiresAccessibility ?? false;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Card(
                child: ListTile(
                  leading: Icon(
                    supported
                        ? Icons.fingerprint_rounded
                        : Icons.do_not_touch_rounded,
                  ),
                  title: Text(
                    supported ? l10n.fingerprintMala : l10n.notSupported,
                  ),
                  subtitle: Text(_statusSummary(context, capability)),
                ),
              ),
              _CapabilityTile(
                icon: Icons.fingerprint_rounded,
                label: l10n.fingerprintSensor,
                value: capability == null
                    ? l10n.unknown
                    : capability.fingerprintSensorAvailable
                    ? l10n.available
                    : l10n.unavailable,
              ),
              _CapabilityTile(
                icon: Icons.swipe_down_rounded,
                label: l10n.fingerprintSwipeGesture,
                value: capability == null
                    ? l10n.unknown
                    : capability.swipeGestureSupported
                    ? l10n.supported
                    : capability.gestureSupportKnown
                    ? l10n.notSupported
                    : l10n.unknown,
              ),
              _CapabilityTile(
                icon: Icons.accessibility_new_rounded,
                label: l10n.accessibilityPermission,
                value: capability == null
                    ? l10n.unknown
                    : capability.accessibilityEnabled
                    ? l10n.enabled
                    : l10n.disabled,
              ),
              SwitchListTile(
                value: supported && settings.enabled,
                onChanged: supported
                    ? (value) => ref
                          .read(fingerprintMalaSettingsProvider.notifier)
                          .setEnabled(value)
                    : null,
                title: Text(l10n.swipeToCount),
                secondary: const Icon(Icons.swipe_down_rounded),
              ),
              SwitchListTile(
                value: settings.vibrationEnabled,
                onChanged: supported
                    ? (value) => ref
                          .read(fingerprintMalaSettingsProvider.notifier)
                          .setVibrationEnabled(value)
                    : null,
                title: Text(l10n.vibration),
                secondary: const Icon(Icons.vibration_rounded),
              ),
              if (accessRequired)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.accessibility_new_rounded),
                    title: Text(l10n.enableAccess),
                    subtitle: Text(
                      'Allow only fingerprint gesture input. DigiMala does not read other app text or screen content.',
                    ),
                    trailing: const Icon(Icons.open_in_new_rounded),
                    onTap: () => service.openAccessibilitySettings(),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  String _statusSummary(
    BuildContext context,
    FingerprintMalaCapability? capability,
  ) {
    final l10n = context.l10n;
    if (capability == null) return l10n.unknown;
    if (!capability.fingerprintSensorAvailable) {
      return '${l10n.fingerprintSensor}: ${l10n.unavailable}';
    }
    if (capability.requiresAccessibility) {
      return '${l10n.fingerprintSensor}: ${l10n.available} · ${l10n.accessRequired}';
    }
    if (capability.swipeGestureSupported) {
      return '${l10n.ready} · ${l10n.swipeToCount}';
    }
    if (!capability.gestureSupportKnown) {
      return '${l10n.fingerprintSwipeGesture}: ${l10n.unknown}';
    }
    return '${l10n.fingerprintSwipeGesture}: ${l10n.notSupported}';
  }
}

class _CapabilityTile extends StatelessWidget {
  const _CapabilityTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(value),
      ),
    );
  }
}
