import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../backend/backend_environment.dart';
import 'supabase_sync_service.dart';
import 'sync_models.dart';
import 'sync_queue_repository.dart';

final backendEnvironmentProvider = Provider<BackendEnvironment>(
  (ref) => BackendEnvironment.current,
);

final syncControllerProvider = NotifierProvider<SyncController, SyncQueueState>(
  SyncController.new,
);

class SyncController extends Notifier<SyncQueueState> {
  Timer? _flushTimer;

  @override
  SyncQueueState build() {
    ref.onDispose(() => _flushTimer?.cancel());
    return ref.watch(syncQueueRepositoryProvider).load();
  }

  Future<void> enqueue({
    required SyncOperationType operationType,
    required String entityId,
    required Map<String, Object?> payload,
  }) async {
    final now = DateTime.now();
    // Deduplicate pending operations for the same (operationType, entityId) so
    // multiple edits or session updates don't bloat the queue.
    final items = [...state.items];
    final existingIndex = items.indexWhere(
      (item) =>
          item.operationType == operationType &&
          item.entityId == entityId &&
          item.status != SyncItemStatus.synced,
    );
    final nextItem = SyncQueueItem(
      id: existingIndex == -1
          ? 'sync_${now.microsecondsSinceEpoch}_${items.length}'
          : items[existingIndex].id,
      operationType: operationType,
      entityId: entityId,
      payload: payload,
      createdAt: existingIndex == -1 ? now : items[existingIndex].createdAt,
      status: SyncItemStatus.pending,
    );
    if (existingIndex == -1) {
      items.add(nextItem);
    } else {
      items[existingIndex] = nextItem;
    }
    state = SyncQueueState(
      items: items,
      lastSyncedAt: state.lastSyncedAt,
      isSyncing: state.isSyncing,
    );
    await ref.read(syncQueueRepositoryProvider).save(state);
    _scheduleBackgroundFlush();
  }

  void _scheduleBackgroundFlush() {
    final env = ref.read(backendEnvironmentProvider);
    if (!env.canUseSupabase) return;
    _flushTimer?.cancel();
    _flushTimer = Timer(const Duration(milliseconds: 350), () {
      unawaited(syncNow(pullAfterPush: false));
    });
  }

  Future<bool> syncNow({bool pullAfterPush = true}) async {
    final env = ref.read(backendEnvironmentProvider);
    if (!env.canUseSupabase) return false;
    return ref
        .read(supabaseSyncServiceProvider)
        .syncAll(pullRemote: pullAfterPush);
  }

  Future<void> retryPending() async {
    final mode = ref.read(backendEnvironmentProvider).mode;
    if (mode == BackendMode.local) return;
    final items = [
      for (final item in state.items)
        if (item.status == SyncItemStatus.failed)
          item.copyWith(status: SyncItemStatus.pending, clearLastError: true)
        else
          item,
    ];
    state = SyncQueueState(
      items: items,
      lastSyncedAt: state.lastSyncedAt,
      isSyncing: state.isSyncing,
    );
    await ref.read(syncQueueRepositoryProvider).save(state);
    await syncNow(pullAfterPush: true);
  }

  void setSyncing(bool syncing) {
    state = SyncQueueState(
      items: state.items,
      lastSyncedAt: state.lastSyncedAt,
      isSyncing: syncing,
    );
  }

  Future<void> markItemResult(
    String id, {
    required bool success,
    String? error,
    bool dropOnSuccess = true,
  }) async {
    final items = <SyncQueueItem>[];
    for (final item in state.items) {
      if (item.id != id) {
        items.add(item);
      } else if (success && !dropOnSuccess) {
        items.add(
          item.copyWith(status: SyncItemStatus.synced, clearLastError: true),
        );
      } else if (!success) {
        items.add(
          item.copyWith(
            status: SyncItemStatus.failed,
            retryCount: item.retryCount + 1,
            lastError: error,
          ),
        );
      }
    }
    state = SyncQueueState(
      items: items,
      lastSyncedAt: success ? DateTime.now() : state.lastSyncedAt,
      isSyncing: state.isSyncing,
    );
    await ref.read(syncQueueRepositoryProvider).save(state);
  }

  Future<void> markAllSynced() async {
    state = SyncQueueState(
      items: const [],
      lastSyncedAt: DateTime.now(),
      isSyncing: false,
    );
    await ref.read(syncQueueRepositoryProvider).save(state);
  }

  Future<void> clearReconstructableCache() async {
    state = SyncQueueState(
      items: const [],
      lastSyncedAt: state.lastSyncedAt,
      isSyncing: false,
    );
    await ref.read(syncQueueRepositoryProvider).save(state);
  }
}
