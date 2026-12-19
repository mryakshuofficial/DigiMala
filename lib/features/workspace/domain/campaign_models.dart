import '../../history/domain/jap_history_models.dart';

enum CampaignStatus { draft, upcoming, active, completed, paused, cancelled }

/// What a member has to do for a session to count toward the campaign.
enum CampaignContributionType { anyJap, selectedJap, malaOnly }

enum ContributionStatus { pending, approved, rejected }

enum ContributionSource { malaSession, manualEntry, adminEntry }

enum WorkspaceActivityType {
  memberJoined,
  requestApproved,
  campaignCreated,
  targetReached,
  contribution,
  // Community events. These stand in for the notifications a backend will
  // send later; nothing is pushed anywhere yet.
  announcementCreated,
  postApproved,
  postRejected,
  commentAdded,
  reportReceived,
  // Event lifecycle. Same purpose: a local record ready for a future
  // notifications module, not a push notification itself.
  eventCreated,
  registrationConfirmed,
  eventStartingSoon,
  eventCancelled,
  eventUpdated,
}

/// Session mode chosen on the Mala screen.
enum MalaSessionMode { personal, workspace, campaign }

T enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

DateTime dateOf(Object? raw, [DateTime? fallback]) =>
    DateTime.tryParse(raw as String? ?? '') ?? fallback ?? DateTime.now();

DateTime? optionalDate(Object? raw) =>
    raw is String ? DateTime.tryParse(raw) : null;

String? optionalText(Object? raw) {
  final value = (raw as String?)?.trim();
  return value == null || value.isEmpty ? null : value;
}

/// Midnight of the given day in local time. Campaign windows are compared on
/// whole local days so a campaign is active for its entire end date.
DateTime startOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day);

DateTime endOfDay(DateTime value) =>
    DateTime(value.year, value.month, value.day, 23, 59, 59, 999);

class JapCampaign {
  const JapCampaign({
    required this.id,
    required this.workspaceId,
    required this.name,
    required this.japId,
    required this.japName,
    required this.mantraText,
    required this.beadTarget,
    required this.groupTarget,
    required this.startAt,
    required this.endAt,
    required this.status,
    required this.contributionType,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.imagePath,
    this.individualTarget,
    this.publicProgress = true,
    this.leaderboardEnabled = true,
    this.anonymousAllowed = true,
    this.autoCountEnabled = true,
    this.approvalRequired = false,
    this.manualEntryAllowed = true,
  });

  final String id;
  final String workspaceId;
  final String name;
  final String? description;
  final String? imagePath;
  final String japId;
  final String japName;
  final String mantraText;
  final int beadTarget;
  final int groupTarget;
  final int? individualTarget;
  final DateTime startAt;
  final DateTime endAt;
  final CampaignStatus status;
  final CampaignContributionType contributionType;
  final bool publicProgress;
  final bool leaderboardEnabled;
  final bool anonymousAllowed;
  final bool autoCountEnabled;
  final bool approvalRequired;
  final bool manualEntryAllowed;
  final String createdBy;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isDraft => status == CampaignStatus.draft;
  bool get isClosed =>
      status == CampaignStatus.completed || status == CampaignStatus.cancelled;
  bool get isEditable => !isClosed;

  /// Status shown to the user. Draft, paused, cancelled and completed are
  /// explicit owner decisions; everything else follows the date window so a
  /// published campaign never looks stale.
  CampaignStatus get effectiveStatus {
    switch (status) {
      case CampaignStatus.draft:
      case CampaignStatus.paused:
      case CampaignStatus.cancelled:
      case CampaignStatus.completed:
        return status;
      case CampaignStatus.upcoming:
      case CampaignStatus.active:
        final now = DateTime.now();
        if (now.isBefore(startOfDay(startAt))) return CampaignStatus.upcoming;
        if (now.isAfter(endOfDay(endAt))) return CampaignStatus.completed;
        return CampaignStatus.active;
    }
  }

  bool get acceptsContributions => effectiveStatus == CampaignStatus.active;

  bool coversDate(DateTime value) =>
      !value.isBefore(startOfDay(startAt)) && !value.isAfter(endOfDay(endAt));

  /// Whether a finished Mala session satisfies this campaign's rules.
  bool acceptsSession(JapHistoryEntry entry) {
    if (!coversDate(entry.endedAt)) return false;
    return switch (contributionType) {
      CampaignContributionType.anyJap => true,
      CampaignContributionType.selectedJap => entry.japId == japId,
      CampaignContributionType.malaOnly => entry.completedMalas > 0,
    };
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'name': name,
    'description': description,
    'imagePath': imagePath,
    'japId': japId,
    'japName': japName,
    'mantraText': mantraText,
    'beadTarget': beadTarget,
    'groupTarget': groupTarget,
    'individualTarget': individualTarget,
    'startAt': startAt.toIso8601String(),
    'endAt': endAt.toIso8601String(),
    'status': status.name,
    'contributionType': contributionType.name,
    'publicProgress': publicProgress,
    'leaderboardEnabled': leaderboardEnabled,
    'anonymousAllowed': anonymousAllowed,
    'autoCountEnabled': autoCountEnabled,
    'approvalRequired': approvalRequired,
    'manualEntryAllowed': manualEntryAllowed,
    'createdBy': createdBy,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory JapCampaign.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final name = (json['name'] as String? ?? '').trim();
    if (id.isEmpty || workspaceId.isEmpty || name.isEmpty) {
      throw const FormatException('Invalid campaign');
    }
    final start = dateOf(json['startAt']);
    var end = dateOf(json['endAt']);
    // Repair records whose window was saved backwards.
    if (end.isBefore(start)) end = start;
    return JapCampaign(
      id: id,
      workspaceId: workspaceId,
      name: name,
      description: optionalText(json['description']),
      imagePath: optionalText(json['imagePath']),
      japId: json['japId'] as String? ?? 'ram_naam',
      japName: json['japName'] as String? ?? 'Ram Naam',
      mantraText: json['mantraText'] as String? ?? 'राम',
      beadTarget: ((json['beadTarget'] as num?)?.toInt() ?? 108).clamp(
        1,
        10000,
      ),
      groupTarget: ((json['groupTarget'] as num?)?.toInt() ?? 10800).clamp(
        1,
        1000000000,
      ),
      individualTarget: (json['individualTarget'] as num?)?.toInt(),
      startAt: start,
      endAt: end,
      status: enumOf(
        CampaignStatus.values,
        json['status'],
        CampaignStatus.draft,
      ),
      contributionType: enumOf(
        CampaignContributionType.values,
        json['contributionType'],
        CampaignContributionType.anyJap,
      ),
      publicProgress: json['publicProgress'] as bool? ?? true,
      leaderboardEnabled: json['leaderboardEnabled'] as bool? ?? true,
      anonymousAllowed: json['anonymousAllowed'] as bool? ?? true,
      autoCountEnabled: json['autoCountEnabled'] as bool? ?? true,
      approvalRequired: json['approvalRequired'] as bool? ?? false,
      manualEntryAllowed: json['manualEntryAllowed'] as bool? ?? true,
      createdBy: json['createdBy'] as String? ?? 'local-owner',
      createdAt: dateOf(json['createdAt']),
      updatedAt: dateOf(json['updatedAt']),
    );
  }

  JapCampaign copyWith({
    String? name,
    String? description,
    String? imagePath,
    String? japId,
    String? japName,
    String? mantraText,
    int? beadTarget,
    int? groupTarget,
    int? individualTarget,
    bool clearIndividualTarget = false,
    DateTime? startAt,
    DateTime? endAt,
    CampaignStatus? status,
    CampaignContributionType? contributionType,
    bool? publicProgress,
    bool? leaderboardEnabled,
    bool? anonymousAllowed,
    bool? autoCountEnabled,
    bool? approvalRequired,
    bool? manualEntryAllowed,
    DateTime? updatedAt,
  }) => JapCampaign(
    id: id,
    workspaceId: workspaceId,
    name: name ?? this.name,
    description: description ?? this.description,
    imagePath: imagePath ?? this.imagePath,
    japId: japId ?? this.japId,
    japName: japName ?? this.japName,
    mantraText: mantraText ?? this.mantraText,
    beadTarget: beadTarget ?? this.beadTarget,
    groupTarget: groupTarget ?? this.groupTarget,
    individualTarget: clearIndividualTarget
        ? null
        : individualTarget ?? this.individualTarget,
    startAt: startAt ?? this.startAt,
    endAt: endAt ?? this.endAt,
    status: status ?? this.status,
    contributionType: contributionType ?? this.contributionType,
    publicProgress: publicProgress ?? this.publicProgress,
    leaderboardEnabled: leaderboardEnabled ?? this.leaderboardEnabled,
    anonymousAllowed: anonymousAllowed ?? this.anonymousAllowed,
    autoCountEnabled: autoCountEnabled ?? this.autoCountEnabled,
    approvalRequired: approvalRequired ?? this.approvalRequired,
    manualEntryAllowed: manualEntryAllowed ?? this.manualEntryAllowed,
    createdBy: createdBy,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
  );
}

/// One jap contribution inside a workspace.
///
/// [campaignId] is null for a plain workspace contribution that is not tied to
/// a campaign. Workspace totals sum every approved record regardless, so a
/// session is never counted twice.
class CampaignContribution {
  const CampaignContribution({
    required this.id,
    required this.workspaceId,
    required this.memberId,
    required this.japCount,
    required this.completedMalas,
    required this.durationMs,
    required this.source,
    required this.status,
    required this.contributedAt,
    this.campaignId,
    this.sessionId,
    this.isAnonymous = false,
    this.note,
    this.approvedAt,
    this.approvedBy,
    this.rejectionReason,
  });

  final String id;
  final String? campaignId;
  final String workspaceId;
  final String memberId;
  final String? sessionId;
  final int japCount;
  final int completedMalas;
  final int durationMs;
  final ContributionSource source;
  final ContributionStatus status;
  final bool isAnonymous;
  final String? note;
  final DateTime contributedAt;
  final DateTime? approvedAt;
  final String? approvedBy;
  final String? rejectionReason;

  bool get isApproved => status == ContributionStatus.approved;
  bool get isPending => status == ContributionStatus.pending;
  Duration get duration => Duration(milliseconds: durationMs);

  Map<String, Object?> toJson() => {
    'id': id,
    'campaignId': campaignId,
    'workspaceId': workspaceId,
    'memberId': memberId,
    'sessionId': sessionId,
    'japCount': japCount,
    'completedMalas': completedMalas,
    'durationMs': durationMs,
    'source': source.name,
    'status': status.name,
    'isAnonymous': isAnonymous,
    'note': note,
    'contributedAt': contributedAt.toIso8601String(),
    'approvedAt': approvedAt?.toIso8601String(),
    'approvedBy': approvedBy,
    'rejectionReason': rejectionReason,
  };

  factory CampaignContribution.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final memberId = json['memberId'] as String? ?? '';
    final japCount = (json['japCount'] as num?)?.toInt() ?? 0;
    if (id.isEmpty ||
        workspaceId.isEmpty ||
        memberId.isEmpty ||
        japCount <= 0) {
      throw const FormatException('Invalid contribution');
    }
    return CampaignContribution(
      id: id,
      campaignId: optionalText(json['campaignId']),
      workspaceId: workspaceId,
      memberId: memberId,
      sessionId: optionalText(json['sessionId']),
      japCount: japCount.clamp(1, 100000000),
      completedMalas: ((json['completedMalas'] as num?)?.toInt() ?? 0).clamp(
        0,
        1000000,
      ),
      durationMs: ((json['durationMs'] as num?)?.toInt() ?? 0).clamp(
        0,
        100000000000,
      ),
      source: enumOf(
        ContributionSource.values,
        json['source'],
        ContributionSource.manualEntry,
      ),
      status: enumOf(
        ContributionStatus.values,
        json['status'],
        ContributionStatus.approved,
      ),
      isAnonymous: json['isAnonymous'] as bool? ?? false,
      note: optionalText(json['note']),
      contributedAt: dateOf(json['contributedAt']),
      approvedAt: optionalDate(json['approvedAt']),
      approvedBy: optionalText(json['approvedBy']),
      rejectionReason: optionalText(json['rejectionReason']),
    );
  }

  CampaignContribution copyWith({
    ContributionStatus? status,
    DateTime? approvedAt,
    String? approvedBy,
    String? rejectionReason,
    bool? isAnonymous,
  }) => CampaignContribution(
    id: id,
    campaignId: campaignId,
    workspaceId: workspaceId,
    memberId: memberId,
    sessionId: sessionId,
    japCount: japCount,
    completedMalas: completedMalas,
    durationMs: durationMs,
    source: source,
    status: status ?? this.status,
    isAnonymous: isAnonymous ?? this.isAnonymous,
    note: note,
    contributedAt: contributedAt,
    approvedAt: approvedAt ?? this.approvedAt,
    approvedBy: approvedBy ?? this.approvedBy,
    rejectionReason: rejectionReason ?? this.rejectionReason,
  );
}

/// Lightweight local activity entry shown on the dashboard.
class WorkspaceActivity {
  const WorkspaceActivity({
    required this.id,
    required this.workspaceId,
    required this.type,
    required this.title,
    required this.createdAt,
  });

  final String id;
  final String workspaceId;
  final WorkspaceActivityType type;
  final String title;
  final DateTime createdAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'type': type.name,
    'title': title,
    'createdAt': createdAt.toIso8601String(),
  };

  factory WorkspaceActivity.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final title = (json['title'] as String? ?? '').trim();
    if (id.isEmpty || workspaceId.isEmpty || title.isEmpty) {
      throw const FormatException('Invalid activity');
    }
    return WorkspaceActivity(
      id: id,
      workspaceId: workspaceId,
      type: enumOf(
        WorkspaceActivityType.values,
        json['type'],
        WorkspaceActivityType.contribution,
      ),
      title: title,
      createdAt: dateOf(json['createdAt']),
    );
  }
}

/// Per-workspace dashboard target and privacy preferences.
class WorkspaceDashboardSettings {
  const WorkspaceDashboardSettings({
    required this.workspaceId,
    this.japTarget = 10800,
    this.showLeaderboard = true,
    this.allowAnonymous = true,
    this.showMemberNames = true,
    this.showExactJapCount = true,
    this.anonymousUserIds = const {},
  });

  final String workspaceId;
  final int japTarget;
  final bool showLeaderboard;
  final bool allowAnonymous;
  final bool showMemberNames;
  final bool showExactJapCount;

  /// Members who chose to contribute anonymously in this workspace.
  final Set<String> anonymousUserIds;

  bool isAnonymousFor(String userId) =>
      allowAnonymous && anonymousUserIds.contains(userId);

  Map<String, Object?> toJson() => {
    'workspaceId': workspaceId,
    'japTarget': japTarget,
    'showLeaderboard': showLeaderboard,
    'allowAnonymous': allowAnonymous,
    'showMemberNames': showMemberNames,
    'showExactJapCount': showExactJapCount,
    'anonymousUserIds': anonymousUserIds.toList(),
  };

  factory WorkspaceDashboardSettings.fromJson(Map<String, Object?> json) {
    final workspaceId = json['workspaceId'] as String? ?? '';
    if (workspaceId.isEmpty) {
      throw const FormatException('Invalid dashboard settings');
    }
    return WorkspaceDashboardSettings(
      workspaceId: workspaceId,
      japTarget: ((json['japTarget'] as num?)?.toInt() ?? 10800).clamp(
        1,
        1000000000,
      ),
      showLeaderboard: json['showLeaderboard'] as bool? ?? true,
      allowAnonymous: json['allowAnonymous'] as bool? ?? true,
      showMemberNames: json['showMemberNames'] as bool? ?? true,
      showExactJapCount: json['showExactJapCount'] as bool? ?? true,
      anonymousUserIds: {
        for (final value
            in json['anonymousUserIds'] as List<Object?>? ?? const [])
          if (value is String && value.isNotEmpty) value,
      },
    );
  }

  WorkspaceDashboardSettings copyWith({
    int? japTarget,
    bool? showLeaderboard,
    bool? allowAnonymous,
    bool? showMemberNames,
    bool? showExactJapCount,
    Set<String>? anonymousUserIds,
  }) => WorkspaceDashboardSettings(
    workspaceId: workspaceId,
    japTarget: japTarget ?? this.japTarget,
    showLeaderboard: showLeaderboard ?? this.showLeaderboard,
    allowAnonymous: allowAnonymous ?? this.allowAnonymous,
    showMemberNames: showMemberNames ?? this.showMemberNames,
    showExactJapCount: showExactJapCount ?? this.showExactJapCount,
    anonymousUserIds: anonymousUserIds ?? this.anonymousUserIds,
  );
}

/// Display-safe contribution row. Privacy has already been applied, so widgets
/// never see a hidden name or an exact count they are not allowed to show.
class ContributorRow {
  const ContributorRow({
    required this.rank,
    required this.memberId,
    required this.displayName,
    required this.japCount,
    required this.completedMalas,
    required this.share,
    required this.isAnonymous,
    required this.showExactCount,
    required this.isCurrentUser,
    this.individualProgress,
  });

  final int rank;
  final String memberId;
  final String displayName;
  final int japCount;
  final int completedMalas;
  final double share;
  final bool isAnonymous;
  final bool showExactCount;
  final bool isCurrentUser;
  final double? individualProgress;
}
