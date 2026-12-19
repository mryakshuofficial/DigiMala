import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/preferences/app_preferences.dart';

final localNotificationServiceProvider = Provider<LocalNotificationService>(
  (ref) => LocalNotificationService(ref.watch(sharedPreferencesProvider)),
);

/// Thin wrapper around `flutter_local_notifications` for on-device reminders
/// only. There is no server component — everything here schedules or shows a
/// notification that originates on this phone.
///
/// Every call is defensive: a plugin or platform failure is swallowed rather
/// than surfaced, so a notification problem can never crash the rest of the
/// app. Fixed small integer ids keep one reminder from silently duplicating.
class LocalNotificationService {
  LocalNotificationService(this._preferences);

  static const _askedKey = 'digimala.notifications.permission_asked.v1';
  static const dailyJapReminderId = 1001;
  static const eventReminderIdBase = 2000000;

  final SharedPreferences _preferences;
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  var _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    try {
      tz_data.initializeTimeZones();
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const settings = InitializationSettings(android: androidSettings);
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } on Object {
      // Leave _initialized false; every call below no-ops safely.
    }
  }

  /// Requests the Android 13+ notification permission once. If the user
  /// already denied it, this does not ask again — matches "handle denial
  /// gracefully, do not repeatedly prompt".
  Future<bool> requestPermissionIfNeeded() async {
    await _ensureInitialized();
    if (_preferences.getBool(_askedKey) == true) {
      return await _hasPermission();
    }
    await _preferences.setBool(_askedKey, true);
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? false;
    } on Object {
      return false;
    }
  }

  Future<bool> _hasPermission() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      return await android?.areNotificationsEnabled() ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> showNow({
    required int id,
    required String title,
    String? body,
    required bool sound,
    required bool vibrate,
  }) async {
    await _ensureInitialized();
    if (!_initialized) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'digimala_general',
            'DigiMala',
            playSound: sound,
            enableVibration: vibrate,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    } on Object {
      // Swallow — history entry (created by the caller) is the source of
      // truth even when the OS-level banner could not be shown.
    }
  }

  /// Schedules the recurring Daily Jap Reminder at [hour]:[minute] local
  /// time. Uses an inexact trigger so no special "exact alarm" permission is
  /// ever required from the user.
  Future<void> scheduleDailyJapReminder({
    required int hour,
    required int minute,
    required String title,
    required String body,
    required bool sound,
    required bool vibrate,
  }) async {
    await _ensureInitialized();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: dailyJapReminderId);
      await _plugin.zonedSchedule(
        id: dailyJapReminderId,
        title: title,
        body: body,
        scheduledDate: _nextInstanceOf(hour, minute),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'digimala_jap_reminder',
            'Daily Jap Reminder',
            playSound: sound,
            enableVibration: vibrate,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } on Object {
      // Best-effort: the in-app preference is still saved either way.
    }
  }

  Future<void> cancelDailyJapReminder() async {
    await _ensureInitialized();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: dailyJapReminderId);
    } on Object {
      // no-op
    }
  }

  /// Schedules a one-shot reminder for a registered event. [eventIdHash]
  /// must be a small stable int derived from the event id so the same event
  /// never produces two reminders.
  Future<void> scheduleEventReminder({
    required int eventIdHash,
    required DateTime fireAt,
    required String title,
    required String body,
    required bool sound,
    required bool vibrate,
  }) async {
    await _ensureInitialized();
    if (!_initialized || fireAt.isBefore(DateTime.now())) return;
    final id = eventReminderIdBase + eventIdHash;
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tz.TZDateTime.from(fireAt, tz.local),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            'digimala_event_reminder',
            'Event Reminders',
            playSound: sound,
            enableVibration: vibrate,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } on Object {
      // no-op
    }
  }

  Future<void> cancelEventReminder(int eventIdHash) async {
    await _ensureInitialized();
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: eventReminderIdBase + eventIdHash);
    } on Object {
      // no-op
    }
  }

  tz.TZDateTime _nextInstanceOf(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }
}

/// Stable small int from a string id, for platforms that need an int
/// notification id. Collisions are astronomically unlikely for this app's
/// scale and are not safety-critical (worst case: one reminder overwrites
/// another with the same hash).
int stableIdHash(String value) => (value.hashCode & 0x7fffffff) % 1000000;
