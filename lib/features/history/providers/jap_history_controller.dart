import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../mala/providers/mala_controller.dart';
import '../domain/jap_history_models.dart';

final japHistoryControllerProvider =
    NotifierProvider<JapHistoryController, JapHistoryState>(
      JapHistoryController.new,
    );

class JapHistoryController extends Notifier<JapHistoryState> {
  static const _storageKey = 'digimala.jap_history.v1';
  late final SharedPreferences _preferences;

  @override
  JapHistoryState build() {
    _preferences = ref.watch(sharedPreferencesProvider);
    return _restore();
  }

  /// Stores a finished session and returns the saved entry, or null when the
  /// session had nothing to record.
  JapHistoryEntry? recordSession(
    MalaSessionState session, {
    JapSessionType type = JapSessionType.personal,
    String? workspaceId,
  }) {
    if (session.totalJap <= 0) return null;
    final endedAt = DateTime.now();
    final jap = session.selectedJap;
    final entry = JapHistoryEntry(
      id: 'session_${session.sessionStartedAt.microsecondsSinceEpoch}',
      japId: jap.id,
      japName: jap.name,
      mantraText: jap.mantraText,
      beadTarget: session.beadTarget,
      totalJap: session.totalJap,
      completedMalas: session.completedMalas,
      durationMs: session.activeDuration(endedAt).inMilliseconds,
      startedAt: session.sessionStartedAt,
      endedAt: endedAt,
      sessionType: type,
      voiceLanguage: session.soundEnabled && jap.voiceEnabled
          ? jap.voiceLanguage
          : null,
      voiceId: session.soundEnabled && jap.voiceEnabled ? jap.voiceId : null,
      workspaceId: workspaceId,
    );
    final entries = [...state.entries];
    final index = entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) {
      entries.add(entry);
    } else {
      entries[index] = entry;
    }
    entries.sort((left, right) => right.endedAt.compareTo(left.endedAt));
    state = state.copyWith(entries: entries);
    _persist();
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.completedJapSession,
            entityId: entry.id,
            payload: entry.toJson(),
          ),
    );
    return entry;
  }

  void mergeFromRemote(List<JapHistoryEntry> remoteEntries) {
    if (remoteEntries.isEmpty) return;
    final byUuid = <String, JapHistoryEntry>{
      for (final item in state.entries) deterministicUuid(item.id): item,
    };
    var changed = false;
    for (final remote in remoteEntries) {
      final key = deterministicUuid(remote.id);
      final existing = byUuid[key];
      if (existing == null ||
          remote.totalJap > existing.totalJap ||
          remote.endedAt.isAfter(existing.endedAt)) {
        byUuid[key] = remote;
        changed = true;
      }
    }
    if (!changed) return;
    final merged = byUuid.values.toList()
      ..sort((left, right) => right.endedAt.compareTo(left.endedAt));
    state = state.copyWith(entries: merged);
    _persist();
  }

  void delete(String id) {
    state = state.copyWith(
      entries: state.entries.where((item) => item.id != id).toList(),
    );
    _persist();
  }

  void setDailyTarget(int value) {
    if (value <= 0 || value > 10000000) return;
    state = state.copyWith(dailyTarget: value);
    _persist();
  }

  void _persist() {
    _preferences.setString(_storageKey, jsonEncode(state.toJson()));
  }

  JapHistoryState _restore() {
    final raw = _preferences.getString(_storageKey);
    if (raw == null) {
      return const JapHistoryState(entries: [], dailyTarget: 1080);
    }
    try {
      return JapHistoryState.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return const JapHistoryState(entries: [], dailyTarget: 1080);
    }
  }
}

class JapHistoryState {
  const JapHistoryState({required this.entries, required this.dailyTarget});
  final List<JapHistoryEntry> entries;
  final int dailyTarget;

  factory JapHistoryState.fromJson(Map<String, Object?> json) {
    final unique = <String, JapHistoryEntry>{};
    for (final item in json['entries'] as List<Object?>? ?? const []) {
      try {
        final entry = JapHistoryEntry.fromJson(
          (item as Map).cast<String, Object?>(),
        );
        unique[entry.id] = entry;
      } on Object {
        // Ignore only the corrupted record.
      }
    }
    final entries = unique.values.toList()
      ..sort((left, right) => right.endedAt.compareTo(left.endedAt));
    return JapHistoryState(
      entries: entries,
      dailyTarget: ((json['dailyTarget'] as num?)?.toInt() ?? 1080).clamp(
        1,
        10000000,
      ),
    );
  }

  PersonalStatistics statistics(DashboardPeriod period, [DateTime? clock]) {
    final now = clock ?? DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = switch (period) {
      DashboardPeriod.today => today,
      DashboardPeriod.sevenDays => today.subtract(const Duration(days: 6)),
      DashboardPeriod.thirtyDays => today.subtract(const Duration(days: 29)),
      DashboardPeriod.all => null,
    };
    final filtered = start == null
        ? entries
        : entries.where((item) => !item.startedAt.isBefore(start)).toList();
    final todayJap = entries
        .where((item) => _sameDay(item.startedAt, today))
        .fold<int>(0, (sum, item) => sum + item.totalJap);
    final activeDays = entries
        .where((item) => item.totalJap > 0)
        .map(
          (item) => DateTime(
            item.startedAt.year,
            item.startedAt.month,
            item.startedAt.day,
          ),
        )
        .toSet();
    final streaks = _streaks(activeDays, today);
    final sevenTotals = List<int>.generate(7, (index) {
      final day = today.subtract(Duration(days: 6 - index));
      return entries
          .where((item) => _sameDay(item.startedAt, day))
          .fold<int>(0, (sum, item) => sum + item.totalJap);
    });
    return PersonalStatistics(
      todayJap: todayJap,
      totalJap: filtered.fold(0, (sum, item) => sum + item.totalJap),
      totalMalas: filtered.fold(0, (sum, item) => sum + item.completedMalas),
      currentStreak: streaks.$1,
      bestStreak: streaks.$2,
      duration: Duration(
        milliseconds: filtered.fold(0, (sum, item) => sum + item.durationMs),
      ),
      dailyTarget: dailyTarget,
      sevenDayTotals: sevenTotals,
    );
  }

  Map<String, Object?> toJson() => {
    'entries': entries.map((item) => item.toJson()).toList(),
    'dailyTarget': dailyTarget,
  };

  JapHistoryState copyWith({
    List<JapHistoryEntry>? entries,
    int? dailyTarget,
  }) => JapHistoryState(
    entries: entries ?? this.entries,
    dailyTarget: dailyTarget ?? this.dailyTarget,
  );

  static bool _sameDay(DateTime left, DateTime right) =>
      left.year == right.year &&
      left.month == right.month &&
      left.day == right.day;

  static (int, int) _streaks(Set<DateTime> days, DateTime today) {
    if (days.isEmpty) return (0, 0);
    final sorted = days.toList()..sort();
    var best = 1;
    var run = 1;
    for (var index = 1; index < sorted.length; index++) {
      if (sorted[index].difference(sorted[index - 1]).inDays == 1) {
        run++;
        if (run > best) best = run;
      } else {
        run = 1;
      }
    }
    var current = 0;
    var cursor = days.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    while (days.contains(cursor)) {
      current++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return (current, best);
  }
}
