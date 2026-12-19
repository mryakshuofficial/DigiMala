import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../features/mala/domain/jap_models.dart';
import '../../../features/mala/providers/mala_controller.dart';
import '../../../l10n/localization_extensions.dart';

class JapVoiceSettingsScreen extends ConsumerWidget {
  const JapVoiceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(malaControllerProvider);
    final controller = ref.read(malaControllerProvider.notifier);
    final jap = state.selectedJap;
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/settings');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text(l10n.japAndVoice),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            DropdownButtonFormField<String>(
              initialValue: state.selectedJapId,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.spa_rounded),
                labelText: l10n.defaultJap,
              ),
              items: state.allJaps
                  .map(
                    (item) => DropdownMenuItem(
                      value: item.id,
                      child: Text(item.name),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null && state.currentBead == 0) {
                  controller.selectJap(value);
                }
              },
            ),
            if (state.currentBead > 0)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.changeJapFromMala,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: const [27, 54, 108].contains(jap.beadTarget)
                  ? jap.beadTarget
                  : -1,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.circle_outlined),
                labelText: l10n.defaultBeads,
              ),
              items: [
                const DropdownMenuItem(value: 27, child: Text('27')),
                const DropdownMenuItem(value: 54, child: Text('54')),
                const DropdownMenuItem(value: 108, child: Text('108')),
                DropdownMenuItem(
                  value: -1,
                  child: Text('${jap.beadTarget} (${l10n.customJap})'),
                ),
              ],
              onChanged: (value) {
                if (value != null && value > 0) {
                  controller.setDefaultBeads(value);
                }
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.record_voice_over_rounded),
              title: Text(l10n.voice),
              value: jap.voiceEnabled,
              onChanged: controller.setVoiceEnabled,
            ),
            DropdownButtonFormField<VoiceLanguage>(
              initialValue: jap.voiceLanguage,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.translate_rounded),
                labelText: l10n.voiceLanguage,
              ),
              items: [
                DropdownMenuItem(
                  value: VoiceLanguage.hindi,
                  child: Text(l10n.hindi),
                ),
                DropdownMenuItem(
                  value: VoiceLanguage.gujarati,
                  child: Text(l10n.gujarati),
                ),
                DropdownMenuItem(
                  value: VoiceLanguage.english,
                  child: Text(l10n.english),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  controller.setVoiceLanguage(value);
                }
              },
            ),
            const SizedBox(height: 10),
            _SettingSlider(
              icon: Icons.speed_rounded,
              label: l10n.speed,
              value: jap.voiceSpeed,
              min: 0.2,
              max: 0.7,
              onChanged: controller.setVoiceSpeed,
            ),
            _SettingSlider(
              icon: Icons.volume_up_rounded,
              label: l10n.volume,
              value: jap.volume,
              min: 0,
              max: 1,
              onChanged: controller.setVolume,
            ),
            DropdownButtonFormField<SpeakInterval>(
              initialValue: jap.speakInterval,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.repeat_rounded),
                labelText: l10n.speakEvery,
              ),
              items: [
                DropdownMenuItem(
                  value: SpeakInterval.everyBead,
                  child: Text(l10n.everyBead),
                ),
                DropdownMenuItem(
                  value: SpeakInterval.every5,
                  child: Text(l10n.every5),
                ),
                DropdownMenuItem(
                  value: SpeakInterval.every10,
                  child: Text(l10n.every10),
                ),
                DropdownMenuItem(
                  value: SpeakInterval.completeOnly,
                  child: Text(l10n.completeOnly),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  controller.setSpeakInterval(value);
                }
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              secondary: const Icon(Icons.vibration_rounded),
              title: Text(l10n.vibration),
              value: jap.vibrationEnabled,
              onChanged: controller.setVibrationEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingSlider extends StatelessWidget {
  const _SettingSlider({
    required this.icon,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  final IconData icon;
  final String label;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon),
      const SizedBox(width: 10),
      SizedBox(width: 70, child: Text(label)),
      Expanded(
        child: Slider(value: value, min: min, max: max, onChanged: onChanged),
      ),
    ],
  );
}
