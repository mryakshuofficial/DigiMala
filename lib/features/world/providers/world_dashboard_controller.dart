import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/supabase_sync_service.dart';
import '../../../core/sync/sync_controller.dart';
import '../../history/domain/jap_history_models.dart';
import '../../history/providers/jap_history_controller.dart';
import '../../workspace/domain/campaign_models.dart' show startOfDay;
import '../../workspace/providers/campaign_controller.dart';
import '../../workspace/providers/membership_controller.dart';
import '../domain/world_dashboard_models.dart';

final worldContributionSharedProvider =
    NotifierProvider<WorldContributionSharedController, bool>(
      WorldContributionSharedController.new,
    );

/// Local-only "include my number in the world total" preference. Purely
/// cosmetic — there is no backend to actually share anything with.
class WorldContributionSharedController extends Notifier<bool> {
  static const _key = 'digimala.world.contribution_shared.v1';
  late final SharedPreferences _preferences;

  @override
  bool build() {
    _preferences = ref.watch(sharedPreferencesProvider);
    return _preferences.getBool(_key) ?? false;
  }

  void set(bool value) {
    state = value;
    _preferences.setBool(_key, value);
  }
}

final remoteWorldStatsProvider =
    FutureProvider.autoDispose<Map<String, Object?>?>((ref) async {
      if (!ref.watch(backendEnvironmentProvider).canUseSupabase) return null;
      return ref.read(supabaseSyncServiceProvider).fetchWorldDashboardStats();
    });

final worldDashboardProvider =
    Provider.family<GlobalDashboardState, DashboardPeriod>((ref, period) {
      final history = ref.watch(japHistoryControllerProvider);
      final campaigns = ref.watch(campaignControllerProvider);
      final identity = ref.watch(currentMemberIdentityProvider);
      final shared = ref.watch(worldContributionSharedProvider);
      final remote = ref.watch(remoteWorldStatsProvider).value;

      final personal = history.statistics(period).totalJap;
      final workspaceTotal = _workspaceContribution(
        campaigns,
        identity?.userId,
        period,
      );

      if (remote != null && (remote['total_jap'] as num? ?? 0) > 0) {
        final remoteTotal = (remote['total_jap'] as num).toInt();
        final remoteToday = (remote['today_jap'] as num? ?? 0).toInt();
        final remoteUsers = (remote['active_users'] as num? ?? 0).toInt();
        final rawMantras =
            remote['popular_mantras'] as List<Object?>? ?? const [];
        final mantras = <MantraStat>[
          for (final item in rawMantras)
            if (item is Map)
              MantraStat(
                name: item['name'] as String? ?? 'Ram Naam',
                japCount: (item['jap_count'] as num? ?? 0).toInt(),
                share: remoteTotal <= 0
                    ? 0
                    : ((item['jap_count'] as num? ?? 0) / remoteTotal)
                          .clamp(0, 1)
                          .toDouble(),
              ),
        ];
        final rawCampaigns =
            remote['global_campaigns'] as List<Object?>? ?? const [];
        final globalCampaigns = <GlobalCampaignPreview>[
          for (final item in rawCampaigns)
            if (item is Map)
              GlobalCampaignPreview(
                name: item['name'] as String? ?? 'Campaign',
                totalJap: (item['total_jap'] as num? ?? 0).toInt(),
                targetJap: (item['target_jap'] as num? ?? 10800).toInt(),
                contributors: (item['contributors'] as num? ?? 0).toInt(),
              ),
        ];
        return GlobalDashboardState(
          selectedPeriod: period,
          totalJap: remoteTotal,
          todayJap: remoteToday,
          activeUsers: remoteUsers,
          countryCount: 1,
          popularMantras: mantras.isEmpty
              ? _samplePopularMantras(period)
              : mantras,
          regionalStats: [
            RegionStat(name: 'Live Community', japCount: remoteTotal, share: 1),
          ],
          globalCampaigns: globalCampaigns.isEmpty
              ? _sampleGlobalCampaigns
              : globalCampaigns,
          userContribution: personal,
          userWorkspaceContribution: workspaceTotal,
          contributionShared: shared,
        );
      }

      return GlobalDashboardState(
        selectedPeriod: period,
        totalJap: _sampleTotalJap(period) + personal,
        todayJap: _sampleTodayJap(period),
        activeUsers: _sampleActiveUsers(period),
        countryCount: _sampleCountries.length,
        popularMantras: _samplePopularMantras(period),
        regionalStats: _sampleRegionalStats(period),
        globalCampaigns: _sampleGlobalCampaigns,
        userContribution: personal,
        userWorkspaceContribution: workspaceTotal,
        contributionShared: shared,
      );
    });

int _workspaceContribution(
  CampaignState campaigns,
  String? userId,
  DashboardPeriod period,
) {
  if (userId == null) return 0;
  final now = DateTime.now();
  final start = switch (period) {
    DashboardPeriod.today => startOfDay(now),
    DashboardPeriod.sevenDays => startOfDay(
      now.subtract(const Duration(days: 6)),
    ),
    DashboardPeriod.thirtyDays => startOfDay(
      now.subtract(const Duration(days: 29)),
    ),
    DashboardPeriod.all => null,
  };
  return campaigns.contributions
      .where(
        (item) =>
            item.memberId == userId &&
            item.isApproved &&
            (start == null || !item.contributedAt.isBefore(start)),
      )
      .fold(0, (sum, item) => sum + item.japCount);
}

// ---------------------------------------------------------------------------
// Local sample data below. Shaped exactly like the fields a future backend
// endpoint would return, so only this section needs to change once one
// exists — no UI code depends on how these numbers are produced.
// ---------------------------------------------------------------------------

const _periodMultiplier = {
  DashboardPeriod.today: 1,
  DashboardPeriod.sevenDays: 6,
  DashboardPeriod.thirtyDays: 22,
  DashboardPeriod.all: 140,
};

int _sampleTotalJap(DashboardPeriod period) =>
    184320 * (_periodMultiplier[period] ?? 1);

int _sampleTodayJap(DashboardPeriod period) =>
    period == DashboardPeriod.today ? 184320 : 22640;

int _sampleActiveUsers(DashboardPeriod period) =>
    3120 + 40 * (_periodMultiplier[period] ?? 1);

const _sampleCountries = ['India', 'USA', 'UK', 'Canada', 'Australia'];

const _baseMantraShares = <String, double>{
  'Ram Naam': 0.38,
  'Om Namah Shivaya': 0.27,
  'Gayatri Mantra': 0.22,
  'Hare Krishna': 0.13,
};

List<MantraStat> _samplePopularMantras(DashboardPeriod period) {
  final total = _sampleTotalJap(period);
  return [
    for (final entry in _baseMantraShares.entries)
      MantraStat(
        name: entry.key,
        japCount: (total * entry.value).round(),
        share: entry.value,
      ),
  ];
}

const _baseRegionShares = <String, double>{
  'India': 0.52,
  'USA': 0.19,
  'UK': 0.11,
  'Canada': 0.10,
  'Australia': 0.08,
};

List<RegionStat> _sampleRegionalStats(DashboardPeriod period) {
  final total = _sampleTotalJap(period);
  return [
    for (final entry in _baseRegionShares.entries)
      RegionStat(
        name: entry.key,
        japCount: (total * entry.value).round(),
        share: entry.value,
      ),
  ];
}

const _sampleGlobalCampaigns = [
  GlobalCampaignPreview(
    name: 'World Peace Sankalp',
    totalJap: 4820000,
    targetJap: 10800000,
    contributors: 18400,
  ),
  GlobalCampaignPreview(
    name: 'Shravan Ram Naam',
    totalJap: 2140000,
    targetJap: 5400000,
    contributors: 9200,
  ),
];
