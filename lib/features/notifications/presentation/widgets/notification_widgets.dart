import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/notification_models.dart';

String notificationCategoryLabel(
  AppLocalizations l10n,
  NotificationCategory category,
) => switch (category) {
  NotificationCategory.dailyJap => l10n.dailyJap,
  NotificationCategory.dailyGoal => l10n.dailyGoal,
  NotificationCategory.streak => l10n.streak,
  NotificationCategory.event => l10n.events,
  NotificationCategory.workspaceUpdates => l10n.workspaceUpdates,
  NotificationCategory.joinApproval => l10n.joinApproval,
  NotificationCategory.campaignUpdates => l10n.campaignUpdates,
  NotificationCategory.announcements => l10n.announcements,
};

IconData notificationCategoryIcon(NotificationCategory category) =>
    switch (category) {
      NotificationCategory.dailyJap => Icons.self_improvement_rounded,
      NotificationCategory.dailyGoal => Icons.flag_rounded,
      NotificationCategory.streak => Icons.local_fire_department_rounded,
      NotificationCategory.event => Icons.event_outlined,
      NotificationCategory.workspaceUpdates => Icons.groups_outlined,
      NotificationCategory.joinApproval => Icons.check_circle_outline_rounded,
      NotificationCategory.campaignUpdates => Icons.campaign_outlined,
      NotificationCategory.announcements => Icons.record_voice_over_outlined,
    };

String eventReminderTimingLabel(
  AppLocalizations l10n,
  EventReminderTiming timing,
) => switch (timing) {
  EventReminderTiming.fifteenMin => l10n.fifteenMinBefore,
  EventReminderTiming.thirtyMin => l10n.thirtyMinBefore,
  EventReminderTiming.oneHour => l10n.oneHourBefore,
  EventReminderTiming.oneDay => l10n.oneDayBefore,
};

String formatTimeOfDayValue(TimeOfDayValue value) {
  final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '$hour12:$minute $period';
}

/// Short relative time such as "2h" or "3d", matching the pattern already
/// used elsewhere in the app for activity timestamps.
String shortNotificationAge(DateTime value, [DateTime? clock]) {
  final diff = (clock ?? DateTime.now()).difference(value);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inHours < 1) return '${diff.inMinutes}m';
  if (diff.inDays < 1) return '${diff.inHours}h';
  if (diff.inDays < 30) return '${diff.inDays}d';
  return '${value.day}/${value.month}';
}
