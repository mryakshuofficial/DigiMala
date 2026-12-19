import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/preferences/app_preferences.dart';
import '../../history/domain/jap_history_models.dart';
import '../data/workspace_activity_repository.dart';
import '../data/workspace_dashboard_settings_repository.dart';
import '../data/workspace_statistics_repository.dart';
import '../domain/campaign_models.dart';
import '../domain/workspace_models.dart';
import 'campaign_controller.dart';
import 'membership_controller.dart';
import 'workspace_controller.dart';

final workspaceDashboardSettingsRepositoryProvider =
    Provider<WorkspaceDashboardSettingsRepository>((ref) {
      return WorkspaceDashboardSettingsRepository(
        ref.watch(sharedPreferencesProvider),
      );
    });

final workspaceActivityRepositoryProvider =
    Provider<WorkspaceActivityRepository>(
      (ref) =>
          WorkspaceActivityRepository(ref.watch(sharedPreferencesProvider)),
    );

const workspaceStatisticsRepository = WorkspaceStatisticsRepository();

final workspaceDashboardControllerProvider =
    NotifierProvider<WorkspaceDashboardController, WorkspaceDashboardState>(
      WorkspaceDashboardController.new,
    );

/// Preset group targets offered when editing the workspace jap target.
const workspaceTargetPresets = <int>[10800, 108000, 540000, 1080000];

class WorkspaceDashboardController extends Notifier<WorkspaceDashboardState> {
  final _random = Random();

  @override
  WorkspaceDashboardState build() {
    return WorkspaceDashboardState(
      settings: ref
          .read(workspaceDashboardSettingsRepositoryProvider)
          .loadAll(),
      activities: ref.read(workspaceActivityRepositoryProvider).loadAll(),
    );
  }

  void setTarget(String workspaceId, int target) {
    if (target <= 0 || target > 1000000000) return;
    _updateSettings(workspaceId, (value) => value.copyWith(japTarget: target));
  }

  /// Contribution history is untouched; only the goal returns to its default.
  void resetTarget(String workspaceId) =>
      setTarget(workspaceId, workspaceTargetPresets.first);

  void setPrivacy(
    String workspaceId, {
    bool? showLeaderboard,
    bool? allowAnonymous,
    bool? showMemberNames,
    bool? showExactJapCount,
  }) {
    _updateSettings(
      workspaceId,
      (value) => value.copyWith(
        showLeaderboard: showLeaderboard,
        allowAnonymous: allowAnonymous,
        showMemberNames: showMemberNames,
        showExactJapCount: showExactJapCount,
      ),
    );
  }

  /// A member's own choice to appear as Anonymous in this workspace.
  void setAnonymousPreference(
    String workspaceId,
    String userId,
    bool anonymous,
  ) {
    _updateSettings(workspaceId, (value) {
      final ids = {...value.anonymousUserIds};
      if (anonymous) {
        ids.add(userId);
      } else {
        ids.remove(userId);
      }
      return value.copyWith(anonymousUserIds: ids);
    });
  }

  void logActivity({
    required String workspaceId,
    required WorkspaceActivityType type,
    required String title,
  }) {
    if (workspaceId.isEmpty || title.trim().isEmpty) return;
    final activity = WorkspaceActivity(
      id: 'activity_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(10000)}',
      workspaceId: workspaceId,
      type: type,
      title: title.trim(),
      createdAt: DateTime.now(),
    );
    state = state.copyWith(activities: [activity, ...state.activities]);
    ref.read(workspaceActivityRepositoryProvider).saveAll(state.activities);
  }

  void _updateSettings(
    String workspaceId,
    WorkspaceDashboardSettings Function(WorkspaceDashboardSettings value)
    transform,
  ) {
    if (workspaceId.isEmpty) return;
    final current = state.settingsFor(workspaceId);
    final settings = {...state.settings, workspaceId: transform(current)};
    state = state.copyWith(settings: settings);
    ref.read(workspaceDashboardSettingsRepositoryProvider).saveAll(settings);
  }
}

class WorkspaceDashboardState {
  const WorkspaceDashboardState({
    required this.settings,
    required this.activities,
  });

  final Map<String, WorkspaceDashboardSettings> settings;
  final List<WorkspaceActivity> activities;

  WorkspaceDashboardSettings settingsFor(String workspaceId) =>
      settings[workspaceId] ??
      WorkspaceDashboardSettings(workspaceId: workspaceId);

  List<WorkspaceActivity> activitiesOf(String workspaceId, {int limit = 6}) {
    final items = [
      for (final item in activities)
        if (item.workspaceId == workspaceId) item,
    ];
    return items.length > limit ? items.sublist(0, limit) : items;
  }

  WorkspaceDashboardState copyWith({
    Map<String, WorkspaceDashboardSettings>? settings,
    List<WorkspaceActivity>? activities,
  }) => WorkspaceDashboardState(
    settings: settings ?? this.settings,
    activities: activities ?? this.activities,
  );
}

/// Role of the signed-in user in a workspace, or null when they are not an
/// active member. Suspended and removed members resolve to null.
final workspaceViewerRoleProvider = Provider.family<WorkspaceRole?, String>((
  ref,
  workspaceId,
) {
  final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
  if (workspace == null) return null;
  final identity = ref.watch(currentMemberIdentityProvider);
  final membership = ref.watch(membershipControllerProvider);
  final userId = identity?.userId;
  if (userId == null) return null;
  final member = membership.memberOf(workspaceId, userId);
  if (member != null) return member.isActive ? member.role : null;
  // A workspace created before memberships existed still belongs to its owner.
  return workspace.ownerId == userId ? WorkspaceRole.owner : null;
});

bool canManageWorkspace(WorkspaceRole? role) =>
    role == WorkspaceRole.owner || role == WorkspaceRole.admin;

typedef StatisticsQuery = ({String workspaceId, DashboardPeriod period});

final workspaceStatisticsProvider =
    Provider.family<WorkspaceStatistics, StatisticsQuery>((ref, query) {
      final membership = ref.watch(membershipControllerProvider);
      final campaigns = ref.watch(campaignControllerProvider);
      final dashboard = ref.watch(workspaceDashboardControllerProvider);
      return workspaceStatisticsRepository.compute(
        workspaceId: query.workspaceId,
        period: query.period,
        members: membership.members,
        contributions: campaigns.contributions,
        campaigns: campaigns.campaigns,
        pendingRequests: membership.pendingRequestsOf(query.workspaceId).length,
        groupTarget: dashboard.settingsFor(query.workspaceId).japTarget,
      );
    });

typedef ContributorQuery = ({
  String workspaceId,
  DashboardPeriod period,
  String? campaignId,
  String anonymousLabel,
});

final workspaceContributorsProvider =
    Provider.family<List<ContributorRow>, ContributorQuery>((ref, query) {
      final membership = ref.watch(membershipControllerProvider);
      final campaignState = ref.watch(campaignControllerProvider);
      final dashboard = ref.watch(workspaceDashboardControllerProvider);
      final identity = ref.watch(currentMemberIdentityProvider);
      final campaign = campaignState.byId(query.campaignId);
      return workspaceStatisticsRepository.contributors(
        workspaceId: query.workspaceId,
        period: query.period,
        members: membership.members,
        contributions: campaignState.contributions,
        settings: dashboard.settingsFor(query.workspaceId),
        anonymousLabel: query.anonymousLabel,
        currentUserId: identity?.userId,
        campaignId: query.campaignId,
        campaignFilterApplied: query.campaignId != null,
        individualTarget: campaign?.individualTarget,
      );
    });
