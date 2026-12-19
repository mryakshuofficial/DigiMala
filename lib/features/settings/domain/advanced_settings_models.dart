import '../../../core/sync/sync_models.dart';

enum AppFontSize { small, normal, large, extraLarge }

enum DataSyncStatus { localOnly, synced, syncing, offline, error }

class PrivacyPreferences {
  const PrivacyPreferences({
    this.publicProfile = false,
    this.showJapCount = true,
    this.showLeaderboardRank = true,
    this.anonymousContribution = false,
    this.workspaceVisibility = true,
    this.activityStatus = true,
  });

  final bool publicProfile;
  final bool showJapCount;
  final bool showLeaderboardRank;
  final bool anonymousContribution;
  final bool workspaceVisibility;
  final bool activityStatus;

  Map<String, Object?> toJson() => {
    'publicProfile': publicProfile,
    'showJapCount': showJapCount,
    'showLeaderboardRank': showLeaderboardRank,
    'anonymousContribution': anonymousContribution,
    'workspaceVisibility': workspaceVisibility,
    'activityStatus': activityStatus,
  };

  factory PrivacyPreferences.fromJson(Map<String, Object?> json) =>
      PrivacyPreferences(
        publicProfile: json['publicProfile'] as bool? ?? false,
        showJapCount: json['showJapCount'] as bool? ?? true,
        showLeaderboardRank: json['showLeaderboardRank'] as bool? ?? true,
        anonymousContribution: json['anonymousContribution'] as bool? ?? false,
        workspaceVisibility: json['workspaceVisibility'] as bool? ?? true,
        activityStatus: json['activityStatus'] as bool? ?? true,
      );

  PrivacyPreferences copyWith({
    bool? publicProfile,
    bool? showJapCount,
    bool? showLeaderboardRank,
    bool? anonymousContribution,
    bool? workspaceVisibility,
    bool? activityStatus,
  }) => PrivacyPreferences(
    publicProfile: publicProfile ?? this.publicProfile,
    showJapCount: showJapCount ?? this.showJapCount,
    showLeaderboardRank: showLeaderboardRank ?? this.showLeaderboardRank,
    anonymousContribution: anonymousContribution ?? this.anonymousContribution,
    workspaceVisibility: workspaceVisibility ?? this.workspaceVisibility,
    activityStatus: activityStatus ?? this.activityStatus,
  );
}

class AdvancedSettingsState {
  const AdvancedSettingsState({
    this.fontSize = AppFontSize.normal,
    this.dynamicPrimaryColor = false,
    this.privacy = const PrivacyPreferences(),
    this.appLock = false,
    this.biometricReady = false,
    this.syncStatus = DataSyncStatus.localOnly,
    this.lastSyncAt,
  });

  final AppFontSize fontSize;
  final bool dynamicPrimaryColor;
  final PrivacyPreferences privacy;
  final bool appLock;
  final bool biometricReady;
  final DataSyncStatus syncStatus;
  final DateTime? lastSyncAt;

  double get textScale => switch (fontSize) {
    AppFontSize.small => 0.92,
    AppFontSize.normal => 1,
    AppFontSize.large => 1.12,
    AppFontSize.extraLarge => 1.24,
  };

  Map<String, Object?> toJson() => {
    'fontSize': fontSize.name,
    'dynamicPrimaryColor': dynamicPrimaryColor,
    'privacy': privacy.toJson(),
    'appLock': appLock,
    'biometricReady': biometricReady,
    'syncStatus': syncStatus.name,
    'lastSyncAt': lastSyncAt?.toIso8601String(),
  };

  factory AdvancedSettingsState.fromJson(Map<String, Object?> json) =>
      AdvancedSettingsState(
        fontSize: AppFontSize.values.firstWhere(
          (value) => value.name == json['fontSize'],
          orElse: () => AppFontSize.normal,
        ),
        dynamicPrimaryColor: json['dynamicPrimaryColor'] as bool? ?? false,
        privacy: json['privacy'] is Map
            ? PrivacyPreferences.fromJson(
                (json['privacy'] as Map).cast<String, Object?>(),
              )
            : const PrivacyPreferences(),
        appLock: json['appLock'] as bool? ?? false,
        biometricReady: json['biometricReady'] as bool? ?? false,
        syncStatus: DataSyncStatus.values.firstWhere(
          (value) => value.name == json['syncStatus'],
          orElse: () => DataSyncStatus.localOnly,
        ),
        lastSyncAt: DateTime.tryParse(json['lastSyncAt'] as String? ?? ''),
      );

  factory AdvancedSettingsState.withSync(
    AdvancedSettingsState base,
    SyncQueueState queue,
  ) {
    final status = queue.hasPendingWork
        ? DataSyncStatus.offline
        : queue.lastSyncedAt == null
        ? DataSyncStatus.localOnly
        : DataSyncStatus.synced;
    return base.copyWith(syncStatus: status, lastSyncAt: queue.lastSyncedAt);
  }

  AdvancedSettingsState copyWith({
    AppFontSize? fontSize,
    bool? dynamicPrimaryColor,
    PrivacyPreferences? privacy,
    bool? appLock,
    bool? biometricReady,
    DataSyncStatus? syncStatus,
    DateTime? lastSyncAt,
    bool clearLastSyncAt = false,
  }) => AdvancedSettingsState(
    fontSize: fontSize ?? this.fontSize,
    dynamicPrimaryColor: dynamicPrimaryColor ?? this.dynamicPrimaryColor,
    privacy: privacy ?? this.privacy,
    appLock: appLock ?? this.appLock,
    biometricReady: biometricReady ?? this.biometricReady,
    syncStatus: syncStatus ?? this.syncStatus,
    lastSyncAt: clearLastSyncAt ? null : lastSyncAt ?? this.lastSyncAt,
  );
}
