import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/notification_models.dart';
import '../providers/notification_controller.dart';
import 'widgets/notification_widgets.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  @override
  void initState() {
    super.initState();
    // Requested only when the user opens reminder settings, and only once
    // ever — the service itself will not re-prompt after a first denial.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationControllerProvider.notifier).requestPermission();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final preferences = ref.watch(
      notificationControllerProvider.select((state) => state.preferences),
    );
    final controller = ref.read(notificationControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationSettings)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            _Heading(l10n.reminders),
            for (final category in NotificationCategory.values)
              SwitchListTile(
                secondary: Icon(notificationCategoryIcon(category)),
                title: Text(notificationCategoryLabel(l10n, category)),
                value: preferences.isEnabled(category),
                onChanged: (value) =>
                    controller.setCategoryEnabled(category, value),
              ),
            const Divider(height: 24),
            _Heading(l10n.dailyJap),
            ListTile(
              leading: const Icon(Icons.access_time_rounded),
              title: Text(l10n.reminderTime),
              trailing: Text(
                formatTimeOfDayValue(preferences.dailyJapReminderTime),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              onTap: () => _pickTime(
                context,
                preferences.dailyJapReminderTime,
                controller.setDailyJapReminderTime,
              ),
            ),
            const Divider(height: 24),
            _Heading(l10n.eventReminder),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final timing in EventReminderTiming.values)
                  ChoiceChip(
                    label: Text(eventReminderTimingLabel(l10n, timing)),
                    selected: preferences.eventReminderTiming == timing,
                    onSelected: (_) =>
                        controller.setEventReminderTiming(timing),
                  ),
              ],
            ),
            const Divider(height: 24),
            _Heading(l10n.sound),
            SwitchListTile(
              secondary: const Icon(Icons.volume_up_rounded),
              title: Text(l10n.sound),
              value: preferences.soundEnabled,
              onChanged: controller.setSoundEnabled,
            ),
            SwitchListTile(
              secondary: const Icon(Icons.vibration_rounded),
              title: Text(l10n.vibration),
              value: preferences.vibrationEnabled,
              onChanged: controller.setVibrationEnabled,
            ),
            const Divider(height: 24),
            _Heading(l10n.quietHours),
            SwitchListTile(
              title: Text(l10n.quietHours),
              value: preferences.quietHoursEnabled,
              onChanged: controller.setQuietHoursEnabled,
            ),
            if (preferences.quietHoursEnabled) ...[
              ListTile(
                leading: const Icon(Icons.bedtime_outlined),
                title: Text(l10n.quietHoursStartLabel),
                trailing: Text(
                  formatTimeOfDayValue(preferences.quietHoursStart),
                ),
                onTap: () => _pickTime(
                  context,
                  preferences.quietHoursStart,
                  controller.setQuietHoursStart,
                ),
              ),
              ListTile(
                leading: const Icon(Icons.wb_sunny_outlined),
                title: Text(l10n.quietHoursEndLabel),
                trailing: Text(formatTimeOfDayValue(preferences.quietHoursEnd)),
                onTap: () => _pickTime(
                  context,
                  preferences.quietHoursEnd,
                  controller.setQuietHoursEnd,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickTime(
    BuildContext context,
    TimeOfDayValue current,
    ValueChanged<TimeOfDayValue> onPicked,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked != null) {
      onPicked(TimeOfDayValue(hour: picked.hour, minute: picked.minute));
    }
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4, top: 4),
    child: Text(label, style: Theme.of(context).textTheme.titleSmall),
  );
}
