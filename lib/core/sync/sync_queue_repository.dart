import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../preferences/app_preferences.dart';
import 'sync_models.dart';

final syncQueueRepositoryProvider = Provider<SyncQueueRepository>(
  (ref) => SyncQueueRepository(ref.watch(sharedPreferencesProvider)),
);

class SyncQueueRepository {
  SyncQueueRepository(this._preferences);

  static const _itemsKey = 'digimala.sync.queue.v1';
  static const _lastSyncedAtKey = 'digimala.sync.last_synced_at.v1';

  final SharedPreferences _preferences;

  SyncQueueState load() {
    final raw = _preferences.getString(_itemsKey);
    final items = <SyncQueueItem>[];
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;
            try {
              items.add(SyncQueueItem.fromJson(item.cast<String, Object?>()));
            } on Object {
              // Keep the rest of the queue readable.
            }
          }
        }
      } on Object {
        // Damaged queue data is ignored; user-created domain data is untouched.
      }
    }
    return SyncQueueState(
      items: items,
      lastSyncedAt: DateTime.tryParse(
        _preferences.getString(_lastSyncedAtKey) ?? '',
      ),
    );
  }

  Future<void> save(SyncQueueState state) async {
    await _preferences.setString(
      _itemsKey,
      jsonEncode(state.items.map((item) => item.toJson()).toList()),
    );
    if (state.lastSyncedAt == null) {
      await _preferences.remove(_lastSyncedAtKey);
    } else {
      await _preferences.setString(
        _lastSyncedAtKey,
        state.lastSyncedAt!.toIso8601String(),
      );
    }
  }

  Future<void> clearReconstructableCache() => _preferences.remove(_itemsKey);
}
