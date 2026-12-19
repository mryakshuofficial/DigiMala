import '../../history/domain/jap_history_models.dart';
import '../domain/campaign_models.dart';
import '../domain/membership_models.dart';

class WorkspaceStatistics {
  const WorkspaceStatistics({
    required this.activeMembers,
    required this.activeToday,
    required this.todayJap,
    required this.periodJap,
    required this.periodMalas,
    required this.totalJap,
    required this.groupTarget,
    required this.pendingRequests,
    required this.pendingApprovals,
    required this.activeCampaigns,
    required this.contributors,
  });

  final int activeMembers;
  final int activeToday;
  final int todayJap;
  final int periodJap;
  final int periodMalas;
  final int totalJap;
  final int groupTarget;
  final int pendingRequests;
  final int pendingApprovals;
  final int activeCampaigns;
  final int contributors;

  int get remaining => (groupTarget - totalJap).clamp(0, groupTarget);
  double get targetProgress =>
      groupTarget <= 0 ? 0 : (totalJap / groupTarget).clamp(0, 1).toDouble();
  bool get targetReached => groupTarget > 0 && totalJap >= groupTarget;
}

/// Derives every workspace dashboard number from the local records.
///
/// Nothing here is stored: statistics are always recomputed from members,
/// contributions and campaigns so a widget can never hold a stale total.
/// Privacy rules are applied here rather than in the UI.
class WorkspaceStatisticsRepository {
  const WorkspaceStatisticsRepository();

  DateTime? periodStart(DashboardPeriod period, DateTime now) {
    final today = startOfDay(now);
    return switch (period) {
      DashboardPeriod.today => today,
      DashboardPeriod.sevenDays => today.subtract(const Duration(days: 6)),
      DashboardPeriod.thirtyDays => today.subtract(const Duration(days: 29)),
      DashboardPeriod.all => null,
    };
  }

  /// Approved contributions for a workspace, optionally narrowed to a period
  /// and a campaign. Contributions from members who are no longer active are
  /// excluded so suspended or removed people never appear in totals.
  List<CampaignContribution> approved({
    required String workspaceId,
    required List<CampaignContribution> contributions,
    required Set<String> activeMemberIds,
    DateTime? from,
    String? campaignId,
    bool campaignFilterApplied = false,
  }) {
    return [
      for (final item in contributions)
        if (item.workspaceId == workspaceId &&
            item.isApproved &&
            activeMemberIds.contains(item.memberId) &&
            (from == null || !item.contributedAt.isBefore(from)) &&
            (!campaignFilterApplied || item.campaignId == campaignId))
          item,
    ];
  }

  WorkspaceStatistics compute({
    required String workspaceId,
    required DashboardPeriod period,
    required List<WorkspaceMember> members,
    required List<CampaignContribution> contributions,
    required List<JapCampaign> campaigns,
    required int pendingRequests,
    required int groupTarget,
    DateTime? clock,
  }) {
    final now = clock ?? DateTime.now();
    final today = startOfDay(now);
    final activeIds = {
      for (final member in members)
        if (member.workspaceId == workspaceId && member.isActive) member.userId,
    };
    final all = approved(
      workspaceId: workspaceId,
      contributions: contributions,
      activeMemberIds: activeIds,
    );
    final from = periodStart(period, now);
    final inPeriod = from == null
        ? all
        : all.where((item) => !item.contributedAt.isBefore(from)).toList();
    final todayItems = all
        .where((item) => !item.contributedAt.isBefore(today))
        .toList();

    return WorkspaceStatistics(
      activeMembers: activeIds.length,
      activeToday: todayItems.map((item) => item.memberId).toSet().length,
      todayJap: todayItems.fold(0, (sum, item) => sum + item.japCount),
      periodJap: inPeriod.fold(0, (sum, item) => sum + item.japCount),
      periodMalas: inPeriod.fold(0, (sum, item) => sum + item.completedMalas),
      totalJap: all.fold(0, (sum, item) => sum + item.japCount),
      groupTarget: groupTarget,
      pendingRequests: pendingRequests,
      pendingApprovals: contributions
          .where((item) => item.workspaceId == workspaceId && item.isPending)
          .length,
      activeCampaigns: campaigns
          .where(
            (item) =>
                item.workspaceId == workspaceId &&
                item.effectiveStatus == CampaignStatus.active,
          )
          .length,
      contributors: inPeriod.map((item) => item.memberId).toSet().length,
    );
  }

  /// Ranked contributor rows with names and counts already made display-safe.
  ///
  /// [anonymousLabel] is passed in so the localized string stays in the UI
  /// layer while the decision to hide a name stays here.
  List<ContributorRow> contributors({
    required String workspaceId,
    required DashboardPeriod period,
    required List<WorkspaceMember> members,
    required List<CampaignContribution> contributions,
    required WorkspaceDashboardSettings settings,
    required String anonymousLabel,
    String? currentUserId,
    String? campaignId,
    bool campaignFilterApplied = false,
    int? individualTarget,
    DateTime? clock,
  }) {
    final now = clock ?? DateTime.now();
    final active = {
      for (final member in members)
        if (member.workspaceId == workspaceId && member.isActive)
          member.userId: member,
    };
    final items = approved(
      workspaceId: workspaceId,
      contributions: contributions,
      activeMemberIds: active.keys.toSet(),
      from: periodStart(period, now),
      campaignId: campaignId,
      campaignFilterApplied: campaignFilterApplied,
    );
    if (items.isEmpty) return const [];

    final japByMember = <String, int>{};
    final malasByMember = <String, int>{};
    final anonymousByMember = <String, bool>{};
    for (final item in items) {
      japByMember[item.memberId] =
          (japByMember[item.memberId] ?? 0) + item.japCount;
      malasByMember[item.memberId] =
          (malasByMember[item.memberId] ?? 0) + item.completedMalas;
      // One anonymous record makes the whole row anonymous: it must never be
      // possible to identify a member by subtracting their named rows.
      anonymousByMember[item.memberId] =
          (anonymousByMember[item.memberId] ?? false) || item.isAnonymous;
    }
    final total = japByMember.values.fold<int>(0, (sum, value) => sum + value);
    final ranked = japByMember.keys.toList()
      ..sort((a, b) {
        final byJap = japByMember[b]!.compareTo(japByMember[a]!);
        if (byJap != 0) return byJap;
        return (active[a]?.displayName ?? a).toLowerCase().compareTo(
          (active[b]?.displayName ?? b).toLowerCase(),
        );
      });

    final rows = <ContributorRow>[];
    for (var index = 0; index < ranked.length; index++) {
      final memberId = ranked[index];
      final jap = japByMember[memberId] ?? 0;
      final isSelf = memberId == currentUserId;
      final anonymous =
          (anonymousByMember[memberId] ?? false) ||
          settings.isAnonymousFor(memberId) ||
          (!settings.showMemberNames && !isSelf);
      rows.add(
        ContributorRow(
          rank: index + 1,
          memberId: memberId,
          // A member always sees their own name, even when hidden from others.
          displayName: anonymous && !isSelf
              ? anonymousLabel
              : active[memberId]?.displayName ?? anonymousLabel,
          japCount: jap,
          completedMalas: malasByMember[memberId] ?? 0,
          share: total <= 0 ? 0 : jap / total,
          isAnonymous: anonymous,
          showExactCount: settings.showExactJapCount || isSelf,
          isCurrentUser: isSelf,
          individualProgress: individualTarget == null || individualTarget <= 0
              ? null
              : (jap / individualTarget).clamp(0, 1).toDouble(),
        ),
      );
    }
    return rows;
  }
}
