enum NotificationCategory {
  dailyJap,
  dailyGoal,
  streak,
  event,
  workspaceUpdates,
  joinApproval,
  campaignUpdates,
  announcements,
}

/// How long before an event start its reminder should fire.
enum EventReminderTiming { fifteenMin, thirtyMin, oneHour, oneDay }

extension EventReminderTimingDuration on EventReminderTiming {
  Duration get lead => switch (this) {
    EventReminderTiming.fifteenMin => const Duration(minutes: 15),
    EventReminderTiming.thirtyMin => const Duration(minutes: 30),
    EventReminderTiming.oneHour => const Duration(hours: 1),
    EventReminderTiming.oneDay => const Duration(days: 1),
  };
}

T _enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

/// A plain hour/minute pair — kept free of `TimeOfDay`/`material.dart` so the
/// domain layer stays UI-framework independent, same as the rest of the app.
class TimeOfDayValue {
  const TimeOfDayValue({required this.hour, required this.minute});

  final int hour;
  final int minute;

  Map<String, Object?> toJson() => {'hour': hour, 'minute': minute};

  factory TimeOfDayValue.fromJson(Map<String, Object?> json) => TimeOfDayValue(
    hour: ((json['hour'] as num?)?.toInt() ?? 7).clamp(0, 23),
    minute: ((json['minute'] as num?)?.toInt() ?? 0).clamp(0, 59),
  );
}

/// User-controlled notification settings. One preference object for the
/// whole app — this is a personal, device-level setting, not per-workspace.
class NotificationPreferences {
  const NotificationPreferences({
    this.categoryEnabled = const {
      NotificationCategory.dailyJap: true,
      NotificationCategory.dailyGoal: true,
      NotificationCategory.streak: true,
      NotificationCategory.event: true,
      NotificationCategory.workspaceUpdates: true,
      NotificationCategory.joinApproval: true,
      NotificationCategory.campaignUpdates: true,
      NotificationCategory.announcements: true,
    },
    this.dailyJapReminderTime = const TimeOfDayValue(hour: 7, minute: 0),
    this.vibrationEnabled = true,
    this.soundEnabled = true,
    this.quietHoursEnabled = false,
    this.quietHoursStart = const TimeOfDayValue(hour: 22, minute: 0),
    this.quietHoursEnd = const TimeOfDayValue(hour: 6, minute: 0),
    this.eventReminderTiming = EventReminderTiming.oneHour,
  });

  final Map<NotificationCategory, bool> categoryEnabled;
  final TimeOfDayValue dailyJapReminderTime;
  final bool vibrationEnabled;
  final bool soundEnabled;
  final bool quietHoursEnabled;
  final TimeOfDayValue quietHoursStart;
  final TimeOfDayValue quietHoursEnd;
  final EventReminderTiming eventReminderTiming;

  bool isEnabled(NotificationCategory category) =>
      categoryEnabled[category] ?? true;

  /// Whether [time] (defaults to now) falls inside the configured quiet
  /// hours window, including a window that wraps past midnight.
  bool isQuietAt([DateTime? clock]) {
    if (!quietHoursEnabled) return false;
    final now = clock ?? DateTime.now();
    final minutes = now.hour * 60 + now.minute;
    final start = quietHoursStart.hour * 60 + quietHoursStart.minute;
    final end = quietHoursEnd.hour * 60 + quietHoursEnd.minute;
    if (start == end) return false;
    return start < end
        ? minutes >= start && minutes < end
        : minutes >= start || minutes < end;
  }

  Map<String, Object?> toJson() => {
    'categoryEnabled': {
      for (final entry in categoryEnabled.entries) entry.key.name: entry.value,
    },
    'dailyJapReminderTime': dailyJapReminderTime.toJson(),
    'vibrationEnabled': vibrationEnabled,
    'soundEnabled': soundEnabled,
    'quietHoursEnabled': quietHoursEnabled,
    'quietHoursStart': quietHoursStart.toJson(),
    'quietHoursEnd': quietHoursEnd.toJson(),
    'eventReminderTiming': eventReminderTiming.name,
  };

  factory NotificationPreferences.fromJson(Map<String, Object?> json) {
    final rawCategories = json['categoryEnabled'];
    final categories = <NotificationCategory, bool>{
      for (final category in NotificationCategory.values)
        category:
            (rawCategories is Map ? rawCategories[category.name] : null)
                as bool? ??
            true,
    };
    return NotificationPreferences(
      categoryEnabled: categories,
      dailyJapReminderTime: json['dailyJapReminderTime'] is Map
          ? TimeOfDayValue.fromJson(
              (json['dailyJapReminderTime'] as Map).cast<String, Object?>(),
            )
          : const TimeOfDayValue(hour: 7, minute: 0),
      vibrationEnabled: json['vibrationEnabled'] as bool? ?? true,
      soundEnabled: json['soundEnabled'] as bool? ?? true,
      quietHoursEnabled: json['quietHoursEnabled'] as bool? ?? false,
      quietHoursStart: json['quietHoursStart'] is Map
          ? TimeOfDayValue.fromJson(
              (json['quietHoursStart'] as Map).cast<String, Object?>(),
            )
          : const TimeOfDayValue(hour: 22, minute: 0),
      quietHoursEnd: json['quietHoursEnd'] is Map
          ? TimeOfDayValue.fromJson(
              (json['quietHoursEnd'] as Map).cast<String, Object?>(),
            )
          : const TimeOfDayValue(hour: 6, minute: 0),
      eventReminderTiming: _enumOf(
        EventReminderTiming.values,
        json['eventReminderTiming'],
        EventReminderTiming.oneHour,
      ),
    );
  }

  NotificationPreferences copyWith({
    Map<NotificationCategory, bool>? categoryEnabled,
    TimeOfDayValue? dailyJapReminderTime,
    bool? vibrationEnabled,
    bool? soundEnabled,
    bool? quietHoursEnabled,
    TimeOfDayValue? quietHoursStart,
    TimeOfDayValue? quietHoursEnd,
    EventReminderTiming? eventReminderTiming,
  }) => NotificationPreferences(
    categoryEnabled: categoryEnabled ?? this.categoryEnabled,
    dailyJapReminderTime: dailyJapReminderTime ?? this.dailyJapReminderTime,
    vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
    soundEnabled: soundEnabled ?? this.soundEnabled,
    quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
    quietHoursStart: quietHoursStart ?? this.quietHoursStart,
    quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
    eventReminderTiming: eventReminderTiming ?? this.eventReminderTiming,
  );
}

/// One entry in the local Notifications screen. Always created locally by
/// this app's own controllers — never delivered by a server.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.category,
    required this.title,
    required this.createdAt,
    this.body,
    this.workspaceId,
    this.route,
    this.isRead = false,
  });

  final String id;
  final NotificationCategory category;
  final String title;
  final String? body;
  final DateTime createdAt;
  final String? workspaceId;

  /// Optional in-app route to open when the entry is tapped.
  final String? route;
  final bool isRead;

  Map<String, Object?> toJson() => {
    'id': id,
    'category': category.name,
    'title': title,
    'body': body,
    'createdAt': createdAt.toIso8601String(),
    'workspaceId': workspaceId,
    'route': route,
    'isRead': isRead,
  };

  factory AppNotification.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final title = (json['title'] as String? ?? '').trim();
    if (id.isEmpty || title.isEmpty) {
      throw const FormatException('Invalid notification');
    }
    return AppNotification(
      id: id,
      category: _enumOf(
        NotificationCategory.values,
        json['category'],
        NotificationCategory.announcements,
      ),
      title: title,
      body: (json['body'] as String?)?.trim().isEmpty ?? true
          ? null
          : (json['body'] as String?)?.trim(),
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      workspaceId: (json['workspaceId'] as String?)?.trim().isEmpty ?? true
          ? null
          : json['workspaceId'] as String?,
      route: (json['route'] as String?)?.trim().isEmpty ?? true
          ? null
          : json['route'] as String?,
      isRead: json['isRead'] as bool? ?? false,
    );
  }

  AppNotification copyWith({bool? isRead}) => AppNotification(
    id: id,
    category: category,
    title: title,
    body: body,
    createdAt: createdAt,
    workspaceId: workspaceId,
    route: route,
    isRead: isRead ?? this.isRead,
  );
}
