import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/locale_controller.dart';
import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../data/notification_history_repository.dart';
import '../data/notification_preferences_repository.dart';
import '../domain/notification_models.dart';
import '../services/local_notification_service.dart';

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferencesRepository>(
      (ref) => NotificationPreferencesRepository(
        ref.watch(sharedPreferencesProvider),
      ),
    );

final notificationHistoryRepositoryProvider =
    Provider<NotificationHistoryRepository>(
      (ref) =>
          NotificationHistoryRepository(ref.watch(sharedPreferencesProvider)),
    );

final notificationControllerProvider =
    NotifierProvider<NotificationController, NotificationState>(
      NotificationController.new,
    );

class NotificationController extends Notifier<NotificationState> {
  final _random = Random();

  @override
  NotificationState build() {
    final preferences = ref
        .read(notificationPreferencesRepositoryProvider)
        .load();
    // Reflect the saved daily reminder on every app start so a schedule
    // survives reinstalls/updates even before the user touches settings.
    if (preferences.isEnabled(NotificationCategory.dailyJap)) {
      _applyDailyJapSchedule(preferences);
    }
    return NotificationState(
      preferences: preferences,
      history: ref.read(notificationHistoryRepositoryProvider).loadAll(),
    );
  }

  // ----------------------------------------------------------- preferences

  Future<bool> requestPermission() =>
      ref.read(localNotificationServiceProvider).requestPermissionIfNeeded();

  void setCategoryEnabled(NotificationCategory category, bool enabled) {
    final categories = {
      ...state.preferences.categoryEnabled,
      category: enabled,
    };
    _updatePreferences(state.preferences.copyWith(categoryEnabled: categories));
    if (category == NotificationCategory.dailyJap) {
      _applyDailyJapSchedule(state.preferences);
    }
  }

  void setDailyJapReminderTime(TimeOfDayValue time) {
    _updatePreferences(state.preferences.copyWith(dailyJapReminderTime: time));
    _applyDailyJapSchedule(state.preferences);
  }

  void setVibrationEnabled(bool value) =>
      _updatePreferences(state.preferences.copyWith(vibrationEnabled: value));

  void setSoundEnabled(bool value) =>
      _updatePreferences(state.preferences.copyWith(soundEnabled: value));

  void setQuietHoursEnabled(bool value) =>
      _updatePreferences(state.preferences.copyWith(quietHoursEnabled: value));

  void setQuietHoursStart(TimeOfDayValue value) =>
      _updatePreferences(state.preferences.copyWith(quietHoursStart: value));

  void setQuietHoursEnd(TimeOfDayValue value) =>
      _updatePreferences(state.preferences.copyWith(quietHoursEnd: value));

  void setEventReminderTiming(EventReminderTiming value) => _updatePreferences(
    state.preferences.copyWith(eventReminderTiming: value),
  );

  void resetPreferences() {
    _updatePreferences(const NotificationPreferences());
    _applyDailyJapSchedule(state.preferences);
  }

  /// Scheduled reminders fire outside the widget tree, so they cannot read
  /// `context.l10n` — this looks up the same generated strings directly from
  /// the user's saved locale instead.
  AppLocalizations get _l10n =>
      lookupAppLocalizations(ref.read(localeControllerProvider));

  void _applyDailyJapSchedule(NotificationPreferences preferences) {
    final service = ref.read(localNotificationServiceProvider);
    if (!preferences.isEnabled(NotificationCategory.dailyJap)) {
      service.cancelDailyJapReminder();
      return;
    }
    service.scheduleDailyJapReminder(
      hour: preferences.dailyJapReminderTime.hour,
      minute: preferences.dailyJapReminderTime.minute,
      title: 'DigiMala',
      body: _l10n.dailyJapReminderBody,
      sound: preferences.soundEnabled,
      vibrate: preferences.vibrationEnabled,
    );
  }

  void _updatePreferences(NotificationPreferences preferences) {
    state = state.copyWith(preferences: preferences);
    ref.read(notificationPreferencesRepositoryProvider).save(preferences);
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.settingsUpsert,
            entityId: 'user_settings',
            payload: {
              'language': ref.read(localeControllerProvider).languageCode,
              'notificationPrefs': preferences.toJson(),
            },
          ),
    );
  }

  // --------------------------------------------------------------- history

  /// Creates a local history entry for [category] and, when the category is
  /// enabled and the app is outside quiet hours, also shows a real Android
  /// notification. Called by other controllers when something notification-
  /// worthy happens — never from inside a `build()` method, so it can never
  /// duplicate on a rebuild.
  void notify({
    required NotificationCategory category,
    required String title,
    String? body,
    String? workspaceId,
    String? route,
  }) {
    final entry = AppNotification(
      id: 'notif_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(100000)}',
      category: category,
      title: title,
      body: body,
      createdAt: DateTime.now(),
      workspaceId: workspaceId,
      route: route,
    );
    final history = [entry, ...state.history];
    state = state.copyWith(history: history);
    ref.read(notificationHistoryRepositoryProvider).saveAll(history);

    if (!state.preferences.isEnabled(category) ||
        state.preferences.isQuietAt()) {
      return;
    }
    ref
        .read(localNotificationServiceProvider)
        .showNow(
          id: stableIdHash(entry.id),
          title: title,
          body: body,
          sound: state.preferences.soundEnabled,
          vibrate: state.preferences.vibrationEnabled,
        );
  }

  void markRead(String id) {
    final history = [
      for (final item in state.history)
        if (item.id == id) item.copyWith(isRead: true) else item,
    ];
    state = state.copyWith(history: history);
    ref.read(notificationHistoryRepositoryProvider).saveAll(history);
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.notificationRead,
            entityId: id,
            payload: {'read': true},
          ),
    );
  }

  void mergeFromRemote(List<AppNotification> remoteNotifications) {
    if (remoteNotifications.isEmpty) return;
    final byUuid = <String, AppNotification>{
      for (final n in state.history) deterministicUuid(n.id): n,
    };
    for (final n in remoteNotifications) {
      final key = deterministicUuid(n.id);
      final existing = byUuid[key];
      byUuid[key] = existing != null && existing.isRead
          ? n.copyWith(isRead: true)
          : n;
    }
    final merged = byUuid.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    state = state.copyWith(history: merged);
    ref.read(notificationHistoryRepositoryProvider).saveAll(merged);
  }

  void markAllRead() {
    final history = [
      for (final item in state.history) item.copyWith(isRead: true),
    ];
    state = state.copyWith(history: history);
    ref.read(notificationHistoryRepositoryProvider).saveAll(history);
  }

  void clearHistory() {
    state = state.copyWith(history: const []);
    ref.read(notificationHistoryRepositoryProvider).saveAll(const []);
  }

  // ------------------------------------------------------- event reminders

  /// Schedules a one-shot Event Reminder ahead of [eventStart], honouring the
  /// user's chosen lead time. A no-op when the category is off.
  void scheduleEventReminder({
    required String eventId,
    required String eventTitle,
    required DateTime eventStart,
  }) {
    if (!state.preferences.isEnabled(NotificationCategory.event)) return;
    final fireAt = eventStart.subtract(
      state.preferences.eventReminderTiming.lead,
    );
    ref
        .read(localNotificationServiceProvider)
        .scheduleEventReminder(
          eventIdHash: stableIdHash(eventId),
          fireAt: fireAt,
          title: 'DigiMala',
          body: eventTitle,
          sound: state.preferences.soundEnabled,
          vibrate: state.preferences.vibrationEnabled,
        );
  }

  void cancelEventReminder(String eventId) {
    ref
        .read(localNotificationServiceProvider)
        .cancelEventReminder(stableIdHash(eventId));
  }
}

class NotificationState {
  const NotificationState({required this.preferences, required this.history});

  final NotificationPreferences preferences;
  final List<AppNotification> history;

  int get unreadCount => history.where((item) => !item.isRead).length;

  NotificationState copyWith({
    NotificationPreferences? preferences,
    List<AppNotification>? history,
  }) => NotificationState(
    preferences: preferences ?? this.preferences,
    history: history ?? this.history,
  );
}
