import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/sync/sync_controller.dart';
import '../../events/domain/event_models.dart';
import '../../events/providers/event_controller.dart';
import '../../history/domain/jap_history_models.dart';
import '../../history/providers/jap_history_controller.dart';
import '../../mala/providers/mala_controller.dart';
import '../../workspace/data/workspace_statistics_repository.dart';
import '../../workspace/domain/campaign_models.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/providers/campaign_controller.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/providers/workspace_dashboard_controller.dart';

final homeHasWorkspaceProvider = Provider<bool>((ref) => true);

final homeControllerProvider = NotifierProvider<HomeController, HomeState>(
  HomeController.new,
);

class HomeController extends Notifier<HomeState> {
  @override
  HomeState build() {
    final mala = ref.watch(malaControllerProvider);
    final history = ref.watch(japHistoryControllerProvider);
    final workspace = ref.watch(workspaceControllerProvider).selectedWorkspace;
    WorkspaceStatistics? workspaceStats;
    JapCampaign? campaign;
    var campaignProgress = 0.0;
    WorkspaceEvent? nextEvent;
    if (workspace != null) {
      workspaceStats = ref.watch(
        workspaceStatisticsProvider((
          workspaceId: workspace.id,
          period: DashboardPeriod.today,
        )),
      );
      final campaigns = ref.watch(campaignControllerProvider);
      final active = campaigns.activeOf(workspace.id);
      if (active.isNotEmpty) {
        campaign = active.first;
        final total = campaigns.approvedTotal(campaign.id);
        campaignProgress = campaign.groupTarget <= 0
            ? 0
            : (total / campaign.groupTarget).clamp(0, 1).toDouble();
      }
      nextEvent = ref.watch(eventControllerProvider).nextEventOf(workspace.id);
    }
    return HomeState.fromLocalData(
      malaSession: mala,
      statistics: history.statistics(DashboardPeriod.all),
      selectedWorkspace: workspace,
      workspaceStatistics: workspaceStats,
      activeCampaign: campaign,
      campaignProgress: campaignProgress,
      nextEvent: nextEvent,
    );
  }

  Future<void> refresh() async {
    state = state.copyWith(isRefreshing: true);
    await ref
        .read(syncControllerProvider.notifier)
        .syncNow(pullAfterPush: true);
    state = state.copyWith(isRefreshing: false);
  }
}

class HomeState {
  const HomeState({
    required this.todayCount,
    required this.dailyTarget,
    required this.malaCount,
    required this.streakDays,
    required this.weeklyProgress,
    required this.selectedMantra,
    required this.beadCount,
    required this.workspace,
    required this.upcomingActivity,
    this.isRefreshing = false,
  });

  factory HomeState.fromLocalData({
    required MalaSessionState malaSession,
    required PersonalStatistics statistics,
    required SpiritualWorkspace? selectedWorkspace,
    WorkspaceStatistics? workspaceStatistics,
    JapCampaign? activeCampaign,
    double campaignProgress = 0,
    WorkspaceEvent? nextEvent,
  }) {
    final activeToday = _isToday(malaSession.sessionStartedAt)
        ? malaSession.totalJap
        : 0;
    return HomeState(
      todayCount: statistics.todayJap + activeToday,
      dailyTarget: statistics.dailyTarget,
      malaCount: statistics.totalMalas + malaSession.completedMalas,
      streakDays: statistics.currentStreak,
      weeklyProgress: statistics.sevenDayTotals
          .map(
            (value) => (value / statistics.dailyTarget).clamp(0, 1).toDouble(),
          )
          .toList(),
      selectedMantra: malaSession.selectedJap.name,
      beadCount: malaSession.beadTarget,
      workspace: selectedWorkspace == null
          ? null
          : HomeWorkspace(
              id: selectedWorkspace.id,
              name: selectedWorkspace.name,
              members: workspaceStatistics?.activeMembers ?? 0,
              todayJap: workspaceStatistics?.todayJap ?? 0,
              progress: workspaceStatistics?.targetProgress ?? 0,
              campaignId: activeCampaign?.id,
              campaignName: activeCampaign?.name,
              campaignProgress: campaignProgress,
            ),
      upcomingActivity: nextEvent == null
          ? null
          : UpcomingActivity(
              workspaceId: nextEvent.workspaceId,
              eventId: nextEvent.id,
              title: nextEvent.title,
              startDateTime: nextEvent.startDateTime,
            ),
    );
  }

  static bool _isToday(DateTime value) {
    final now = DateTime.now();
    return value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
  }

  final int todayCount;
  final int dailyTarget;
  final int malaCount;
  final int streakDays;
  final List<double> weeklyProgress;
  final String selectedMantra;
  final int beadCount;
  final HomeWorkspace? workspace;
  final UpcomingActivity? upcomingActivity;
  final bool isRefreshing;

  double get dailyProgress =>
      dailyTarget == 0 ? 0 : (todayCount / dailyTarget).clamp(0, 1).toDouble();

  int get completedGoals => weeklyProgress.where((value) => value >= 1).length;

  HomeState copyWith({bool? isRefreshing}) {
    return HomeState(
      todayCount: todayCount,
      dailyTarget: dailyTarget,
      malaCount: malaCount,
      streakDays: streakDays,
      weeklyProgress: weeklyProgress,
      selectedMantra: selectedMantra,
      beadCount: beadCount,
      workspace: workspace,
      upcomingActivity: upcomingActivity,
      isRefreshing: isRefreshing ?? this.isRefreshing,
    );
  }
}

class HomeWorkspace {
  const HomeWorkspace({
    required this.id,
    required this.name,
    required this.members,
    required this.todayJap,
    required this.progress,
    this.campaignId,
    this.campaignName,
    this.campaignProgress = 0,
  });

  final String id;
  final String name;
  final int members;
  final int todayJap;
  final double progress;
  final String? campaignId;
  final String? campaignName;
  final double campaignProgress;
}

/// The soonest upcoming/live event in the selected workspace. Null when no
/// workspace is selected or it has no upcoming event — Personal Home never
/// shows a fabricated activity.
class UpcomingActivity {
  const UpcomingActivity({
    required this.workspaceId,
    required this.eventId,
    required this.title,
    required this.startDateTime,
  });

  final String workspaceId;
  final String eventId;
  final String title;
  final DateTime startDateTime;
}
