import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../history/domain/jap_history_models.dart';
import '../../notifications/domain/notification_models.dart';
import '../../notifications/providers/notification_controller.dart';
import '../data/campaign_contribution_repository.dart';
import '../data/jap_campaign_repository.dart';
import '../domain/campaign_models.dart';
import 'membership_controller.dart';
import 'workspace_controller.dart';

final japCampaignRepositoryProvider = Provider<JapCampaignRepository>((ref) {
  return JapCampaignRepository(ref.watch(sharedPreferencesProvider));
});

final campaignContributionRepositoryProvider =
    Provider<CampaignContributionRepository>((ref) {
      return CampaignContributionRepository(
        ref.watch(sharedPreferencesProvider),
      );
    });

final campaignControllerProvider =
    NotifierProvider<CampaignController, CampaignState>(CampaignController.new);

/// Everything the campaign form collects, so the multi-step UI can hand one
/// value to the controller instead of a dozen arguments.
class CampaignDraftInput {
  const CampaignDraftInput({
    required this.name,
    required this.japId,
    required this.japName,
    required this.mantraText,
    required this.beadTarget,
    required this.groupTarget,
    required this.startAt,
    required this.endAt,
    required this.contributionType,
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
  final CampaignContributionType contributionType;
  final bool publicProgress;
  final bool leaderboardEnabled;
  final bool anonymousAllowed;
  final bool autoCountEnabled;
  final bool approvalRequired;
  final bool manualEntryAllowed;

  bool get isValid =>
      name.trim().isNotEmpty &&
      groupTarget > 0 &&
      beadTarget > 0 &&
      !endOfDay(endAt).isBefore(startOfDay(startAt));
}

class CampaignController extends Notifier<CampaignState> {
  static const int manualEntryMax = 100000;

  final _random = Random();
  var _busy = false;

  @override
  CampaignState build() {
    ref.listen(workspaceControllerProvider, (previous, next) {
      _dropOrphans({for (final item in next.workspaces) item.id});
    });
    final known = {
      for (final item in ref.read(workspaceControllerProvider).workspaces)
        item.id,
    };
    return _reconcile(
      CampaignState(
        campaigns: ref.read(japCampaignRepositoryProvider).loadAll(),
        contributions: ref
            .read(campaignContributionRepositoryProvider)
            .loadAll(),
      ),
      known,
    );
  }

  // -------------------------------------------------------------- campaigns

  JapCampaign? saveCampaign(
    CampaignDraftInput input, {
    required String workspaceId,
    required String createdBy,
    required bool publish,
    String? campaignId,
  }) {
    if (_busy || !input.isValid) return null;
    _busy = true;
    try {
      final now = DateTime.now();
      final existing = campaignId == null ? null : state.byId(campaignId);
      // A closed campaign is read-only.
      if (existing != null && existing.isClosed) return null;
      final status = publish
          ? (now.isBefore(startOfDay(input.startAt))
                ? CampaignStatus.upcoming
                : CampaignStatus.active)
          : (existing?.status ?? CampaignStatus.draft);
      final campaign = JapCampaign(
        id: existing?.id ?? _newId('campaign'),
        workspaceId: workspaceId,
        name: input.name.trim(),
        description: input.description?.trim().isEmpty ?? true
            ? null
            : input.description!.trim(),
        imagePath: input.imagePath,
        japId: input.japId,
        japName: input.japName,
        mantraText: input.mantraText,
        beadTarget: input.beadTarget,
        groupTarget: input.groupTarget,
        individualTarget: input.individualTarget,
        startAt: input.startAt,
        endAt: input.endAt,
        status: publish ? status : (existing?.status ?? CampaignStatus.draft),
        contributionType: input.contributionType,
        publicProgress: input.publicProgress,
        leaderboardEnabled: input.leaderboardEnabled,
        anonymousAllowed: input.anonymousAllowed,
        autoCountEnabled: input.autoCountEnabled,
        approvalRequired: input.approvalRequired,
        manualEntryAllowed: input.manualEntryAllowed,
        createdBy: existing?.createdBy ?? createdBy,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      final campaigns = [...state.campaigns]
        ..removeWhere((item) => item.id == campaign.id)
        ..add(campaign);
      _apply(campaigns: campaigns);
      _enqueueCampaign(campaign);
      return campaign;
    } finally {
      _busy = false;
    }
  }

  void setStatus(String campaignId, CampaignStatus status) {
    final campaign = state.byId(campaignId);
    // Contributions are preserved: a closed campaign simply stops accepting.
    if (campaign == null || campaign.isClosed) return;
    final updated = campaign.copyWith(status: status);
    _replaceCampaign(updated);
    _enqueueCampaign(updated);
  }

  void publish(String campaignId) {
    final campaign = state.byId(campaignId);
    if (campaign == null || !campaign.isDraft) return;
    final updated = campaign.copyWith(
      status: DateTime.now().isBefore(startOfDay(campaign.startAt))
          ? CampaignStatus.upcoming
          : CampaignStatus.active,
    );
    _replaceCampaign(updated);
    _enqueueCampaign(updated);
  }

  /// Only a draft may be erased; everything else keeps its history.
  void deleteDraft(String campaignId) {
    final campaign = state.byId(campaignId);
    if (campaign == null || !campaign.isDraft) return;
    _apply(
      campaigns: state.campaigns
          .where((item) => item.id != campaignId)
          .toList(),
      contributions: state.contributions
          .where((item) => item.campaignId != campaignId)
          .toList(),
    );
  }

  // ----------------------------------------------------------- contributions

  /// The campaign a finished workspace session should count toward when the
  /// member did not pick one explicitly.
  JapCampaign? autoCampaignFor(String workspaceId, JapHistoryEntry entry) {
    final matches = [
      for (final campaign in state.campaigns)
        if (campaign.workspaceId == workspaceId &&
            campaign.autoCountEnabled &&
            campaign.acceptsContributions &&
            campaign.acceptsSession(entry))
          campaign,
    ]..sort((a, b) => b.startAt.compareTo(a.startAt));
    return matches.isEmpty ? null : matches.first;
  }

  /// Creates or refreshes the single contribution record for a mala session.
  ///
  /// A session is recorded again each time it grows (for example when the
  /// member keeps going past the first completed mala). The existing record is
  /// updated in place so the totals stay right without ever creating a second
  /// contribution for the same session.
  CampaignContribution? recordSession({
    required String workspaceId,
    required String memberId,
    required JapHistoryEntry entry,
    required bool isAnonymous,
    String? campaignId,
  }) {
    if (entry.totalJap <= 0) return null;
    final existing = state.contributionById('contribution_${entry.id}');
    if (existing != null) {
      if (existing.japCount >= entry.totalJap) return existing;
      final refreshed = CampaignContribution(
        id: existing.id,
        campaignId: existing.campaignId,
        workspaceId: existing.workspaceId,
        memberId: existing.memberId,
        sessionId: existing.sessionId,
        japCount: entry.totalJap,
        completedMalas: entry.completedMalas,
        durationMs: entry.durationMs,
        source: existing.source,
        status: existing.status,
        isAnonymous: existing.isAnonymous,
        note: existing.note,
        contributedAt: entry.endedAt,
        approvedAt: existing.approvedAt,
        approvedBy: existing.approvedBy,
      );
      _replaceContribution(refreshed);
      _enqueueContribution(refreshed);
      return refreshed;
    }

    var campaign = campaignId == null ? null : state.byId(campaignId);
    if (campaign != null &&
        (campaign.workspaceId != workspaceId ||
            !campaign.acceptsContributions ||
            !campaign.acceptsSession(entry))) {
      campaign = null;
    }
    campaign ??= autoCampaignFor(workspaceId, entry);

    final now = DateTime.now();
    final needsApproval = campaign?.approvalRequired ?? false;
    final contribution = CampaignContribution(
      id: 'contribution_${entry.id}',
      campaignId: campaign?.id,
      workspaceId: workspaceId,
      memberId: memberId,
      sessionId: entry.id,
      japCount: entry.totalJap,
      completedMalas: entry.completedMalas,
      durationMs: entry.durationMs,
      source: ContributionSource.malaSession,
      status: needsApproval
          ? ContributionStatus.pending
          : ContributionStatus.approved,
      isAnonymous: isAnonymous && (campaign?.anonymousAllowed ?? true),
      contributedAt: entry.endedAt,
      approvedAt: needsApproval ? null : now,
    );
    _apply(contributions: [...state.contributions, contribution]);
    _enqueueContribution(contribution);
    return contribution;
  }

  /// Member-entered contribution. Returns null when the value is out of range
  /// or a submission is already in flight.
  CampaignContribution? addManualContribution({
    required String workspaceId,
    required String memberId,
    required int japCount,
    required DateTime contributedAt,
    required bool isAnonymous,
    String? campaignId,
    int completedMalas = 0,
    String? note,
    bool byAdmin = false,
    String? enteredBy,
  }) {
    if (_busy || japCount <= 0 || japCount > manualEntryMax) return null;
    if (completedMalas < 0 || completedMalas > manualEntryMax) return null;
    final campaign = campaignId == null ? null : state.byId(campaignId);
    if (campaign != null && !campaign.acceptsContributions) return null;
    if (campaign != null && !campaign.manualEntryAllowed && !byAdmin) {
      return null;
    }
    _busy = true;
    try {
      final now = DateTime.now();
      final needsApproval = (campaign?.approvalRequired ?? false) && !byAdmin;
      final contribution = CampaignContribution(
        id: _newId('contribution'),
        campaignId: campaign?.id,
        workspaceId: workspaceId,
        memberId: memberId,
        japCount: japCount,
        completedMalas: completedMalas,
        durationMs: 0,
        source: byAdmin
            ? ContributionSource.adminEntry
            : ContributionSource.manualEntry,
        status: needsApproval
            ? ContributionStatus.pending
            : ContributionStatus.approved,
        isAnonymous: isAnonymous && (campaign?.anonymousAllowed ?? true),
        note: note?.trim().isEmpty ?? true ? null : note!.trim(),
        contributedAt: contributedAt,
        approvedAt: needsApproval ? null : now,
        approvedBy: needsApproval ? null : enteredBy,
      );
      _apply(contributions: [...state.contributions, contribution]);
      _enqueueContribution(contribution);
      return contribution;
    } finally {
      _busy = false;
    }
  }

  void approveContribution(String id, {required String reviewerId}) {
    final contribution = state.contributionById(id);
    if (contribution == null || !contribution.isPending) return;
    final updated = contribution.copyWith(
      status: ContributionStatus.approved,
      approvedAt: DateTime.now(),
      approvedBy: reviewerId,
    );
    _replaceContribution(updated);
    _enqueueContribution(updated);
    // Only the contributor whose entry this is should be told — not every
    // reviewer who happens to run this on their own device.
    if (contribution.memberId ==
        ref.read(currentMemberIdentityProvider)?.userId) {
      final campaign = state.byId(contribution.campaignId);
      ref
          .read(notificationControllerProvider.notifier)
          .notify(
            category: NotificationCategory.campaignUpdates,
            title: campaign?.name ?? contribution.workspaceId,
            workspaceId: contribution.workspaceId,
            route: campaign == null
                ? null
                : '/workspaces/${contribution.workspaceId}/campaigns/${campaign.id}',
          );
    }
  }

  void rejectContribution(
    String id, {
    required String reviewerId,
    String? reason,
  }) {
    final contribution = state.contributionById(id);
    if (contribution == null || !contribution.isPending) return;
    final trimmed = reason?.trim();
    final updated = contribution.copyWith(
      status: ContributionStatus.rejected,
      approvedAt: DateTime.now(),
      approvedBy: reviewerId,
      rejectionReason: trimmed == null || trimmed.isEmpty
          ? null
          : trimmed.substring(0, min(trimmed.length, 120)),
    );
    _replaceContribution(updated);
    _enqueueContribution(updated);
  }

  void mergeFromRemote({
    required List<JapCampaign> campaigns,
    required List<CampaignContribution> contributions,
  }) {
    final campMap = <String, JapCampaign>{
      for (final c in state.campaigns) deterministicUuid(c.id): c,
    };
    for (final c in campaigns) {
      campMap[deterministicUuid(c.id)] = c;
    }
    final contribMap = <String, CampaignContribution>{
      for (final cc in state.contributions) deterministicUuid(cc.id): cc,
    };
    for (final cc in contributions) {
      final key = deterministicUuid(cc.id);
      final existing = contribMap[key];
      if (existing == null || cc.japCount >= existing.japCount) {
        contribMap[key] = cc;
      }
    }
    _apply(
      campaigns: campMap.values.toList(),
      contributions: contribMap.values.toList(),
    );
  }

  void _enqueueCampaign(JapCampaign campaign) {
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.campaignUpsert,
            entityId: campaign.id,
            payload: campaign.toJson(),
          ),
    );
  }

  void _enqueueContribution(CampaignContribution contribution) {
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: contribution.campaignId == null
                ? SyncOperationType.workspaceContribution
                : SyncOperationType.campaignContribution,
            entityId: contribution.id,
            payload: contribution.toJson(),
          ),
    );
  }

  // -------------------------------------------------------------- internals

  void _replaceCampaign(JapCampaign campaign) {
    _apply(
      campaigns: [
        for (final item in state.campaigns)
          if (item.id == campaign.id) campaign else item,
      ],
    );
  }

  void _replaceContribution(CampaignContribution contribution) {
    _apply(
      contributions: [
        for (final item in state.contributions)
          if (item.id == contribution.id) contribution else item,
      ],
    );
  }

  void _dropOrphans(Set<String> knownWorkspaceIds) {
    final next = _reconcile(state, knownWorkspaceIds);
    if (!identical(next, state)) {
      state = next;
      _persist();
    }
  }

  CampaignState _reconcile(CampaignState current, Set<String> known) {
    final campaigns = current.campaigns
        .where((item) => known.contains(item.workspaceId))
        .toList();
    final campaignIds = {for (final item in campaigns) item.id};
    final contributions = [
      for (final item in current.contributions)
        if (known.contains(item.workspaceId))
          // A contribution whose campaign vanished stays as a plain workspace
          // contribution instead of disappearing from the totals.
          if (item.campaignId == null || campaignIds.contains(item.campaignId))
            item
          else
            CampaignContribution(
              id: item.id,
              workspaceId: item.workspaceId,
              memberId: item.memberId,
              sessionId: item.sessionId,
              japCount: item.japCount,
              completedMalas: item.completedMalas,
              durationMs: item.durationMs,
              source: item.source,
              status: item.status,
              isAnonymous: item.isAnonymous,
              note: item.note,
              contributedAt: item.contributedAt,
              approvedAt: item.approvedAt,
              approvedBy: item.approvedBy,
            ),
    ];
    if (campaigns.length == current.campaigns.length &&
        contributions.length == current.contributions.length) {
      final unchanged = !contributions.asMap().entries.any(
        (entry) => !identical(entry.value, current.contributions[entry.key]),
      );
      if (unchanged) return current;
    }
    return CampaignState(campaigns: campaigns, contributions: contributions);
  }

  void _apply({
    List<JapCampaign>? campaigns,
    List<CampaignContribution>? contributions,
  }) {
    state = CampaignState(
      campaigns: campaigns ?? state.campaigns,
      contributions: contributions ?? state.contributions,
    );
    _persist();
  }

  void _persist() {
    ref.read(japCampaignRepositoryProvider).saveAll(state.campaigns);
    ref
        .read(campaignContributionRepositoryProvider)
        .saveAll(state.contributions);
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(100000)}';
}

class CampaignState {
  const CampaignState({required this.campaigns, required this.contributions});

  final List<JapCampaign> campaigns;
  final List<CampaignContribution> contributions;

  JapCampaign? byId(String? id) {
    if (id == null) return null;
    for (final item in campaigns) {
      if (item.id == id) return item;
    }
    return null;
  }

  CampaignContribution? contributionById(String id) {
    for (final item in contributions) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool hasSession(String workspaceId, String sessionId) => contributions.any(
    (item) => item.workspaceId == workspaceId && item.sessionId == sessionId,
  );

  List<JapCampaign> ofWorkspace(String workspaceId) => [
    for (final item in campaigns)
      if (item.workspaceId == workspaceId) item,
  ]..sort((a, b) => b.startAt.compareTo(a.startAt));

  List<JapCampaign> byStatus(String workspaceId, CampaignStatus status) => [
    for (final item in ofWorkspace(workspaceId))
      if (item.effectiveStatus == status) item,
  ];

  /// Campaigns a member can currently contribute to.
  List<JapCampaign> activeOf(String workspaceId) =>
      byStatus(workspaceId, CampaignStatus.active);

  List<CampaignContribution> pendingOf(String workspaceId) => [
    for (final item in contributions)
      if (item.workspaceId == workspaceId && item.isPending) item,
  ]..sort((a, b) => b.contributedAt.compareTo(a.contributedAt));

  int approvedTotal(String campaignId) => contributions
      .where((item) => item.campaignId == campaignId && item.isApproved)
      .fold(0, (sum, item) => sum + item.japCount);

  int memberTotal(String campaignId, String memberId) => contributions
      .where(
        (item) =>
            item.campaignId == campaignId &&
            item.memberId == memberId &&
            item.isApproved,
      )
      .fold(0, (sum, item) => sum + item.japCount);

  int contributorCount(String campaignId) => contributions
      .where((item) => item.campaignId == campaignId && item.isApproved)
      .map((item) => item.memberId)
      .toSet()
      .length;
}
