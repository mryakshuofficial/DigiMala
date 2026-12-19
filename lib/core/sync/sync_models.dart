enum SyncOperationType {
  completedJapSession,
  workspaceUpsert,
  workspaceContribution,
  campaignUpsert,
  campaignContribution,
  memberMutation,
  joinDecision,
  invitationCreate,
  postCreation,
  postModeration,
  commentCreation,
  reactionUpdate,
  reportCreation,
  eventUpsert,
  eventRegistration,
  libraryUpsert,
  savedLibraryState,
  notificationRead,
  settingsUpsert,
}

enum SyncItemStatus { pending, syncing, synced, failed }

class SyncQueueItem {
  const SyncQueueItem({
    required this.id,
    required this.operationType,
    required this.entityId,
    required this.payload,
    required this.createdAt,
    this.retryCount = 0,
    this.status = SyncItemStatus.pending,
    this.lastError,
  });

  final String id;
  final SyncOperationType operationType;
  final String entityId;
  final Map<String, Object?> payload;
  final DateTime createdAt;
  final int retryCount;
  final SyncItemStatus status;
  final String? lastError;

  Map<String, Object?> toJson() => {
    'id': id,
    'operationType': operationType.name,
    'entityId': entityId,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
    'retryCount': retryCount,
    'status': status.name,
    'lastError': lastError,
  };

  factory SyncQueueItem.fromJson(Map<String, Object?> json) {
    final id = (json['id'] as String? ?? '').trim();
    final entityId = (json['entityId'] as String? ?? '').trim();
    if (id.isEmpty || entityId.isEmpty) {
      throw const FormatException('Invalid sync item');
    }
    return SyncQueueItem(
      id: id,
      operationType: SyncOperationType.values.firstWhere(
        (value) => value.name == json['operationType'],
        orElse: () => SyncOperationType.completedJapSession,
      ),
      entityId: entityId,
      payload: json['payload'] is Map
          ? (json['payload'] as Map).cast<String, Object?>()
          : const {},
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      retryCount: ((json['retryCount'] as num?)?.toInt() ?? 0).clamp(0, 100),
      status: SyncItemStatus.values.firstWhere(
        (value) => value.name == json['status'],
        orElse: () => SyncItemStatus.pending,
      ),
      lastError: json['lastError'] as String?,
    );
  }

  SyncQueueItem copyWith({
    Map<String, Object?>? payload,
    int? retryCount,
    SyncItemStatus? status,
    String? lastError,
    bool clearLastError = false,
  }) => SyncQueueItem(
    id: id,
    operationType: operationType,
    entityId: entityId,
    payload: payload ?? this.payload,
    createdAt: createdAt,
    retryCount: retryCount ?? this.retryCount,
    status: status ?? this.status,
    lastError: clearLastError ? null : lastError ?? this.lastError,
  );
}

class SyncQueueState {
  const SyncQueueState({
    required this.items,
    this.lastSyncedAt,
    this.isSyncing = false,
  });

  final List<SyncQueueItem> items;
  final DateTime? lastSyncedAt;
  final bool isSyncing;

  int get pendingCount => items
      .where(
        (item) =>
            item.status == SyncItemStatus.pending ||
            item.status == SyncItemStatus.syncing,
      )
      .length;

  int get failedCount =>
      items.where((item) => item.status == SyncItemStatus.failed).length;

  bool get hasPendingWork => pendingCount > 0 || failedCount > 0;
}
