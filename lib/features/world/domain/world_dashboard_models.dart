import '../../history/domain/jap_history_models.dart';

/// One row in the Popular Mantras section.
class MantraStat {
  const MantraStat({
    required this.name,
    required this.japCount,
    required this.share,
  });

  final String name;
  final int japCount;
  final double share;
}

/// One row in the Countries / Regions section.
class RegionStat {
  const RegionStat({
    required this.name,
    required this.japCount,
    required this.share,
  });

  final String name;
  final int japCount;
  final double share;
}

/// One card in the Global Campaign Preview section.
class GlobalCampaignPreview {
  const GlobalCampaignPreview({
    required this.name,
    required this.totalJap,
    required this.targetJap,
    required this.contributors,
  });

  final String name;
  final int totalJap;
  final int targetJap;
  final int contributors;

  double get progress =>
      targetJap <= 0 ? 0 : (totalJap / targetJap).clamp(0, 1).toDouble();
}

/// Everything the World tab shows. Aggregate figures (totalJap, activeUsers,
/// countryCount, popularMantras, regionalStats, globalCampaigns) are locally
/// generated sample data shaped exactly like a future backend response would
/// be, so swapping in a real API later only touches the repository, not the
/// UI. [userContribution] is never sample data — it is the signed-in
/// member's own real local total.
class GlobalDashboardState {
  const GlobalDashboardState({
    required this.selectedPeriod,
    required this.totalJap,
    required this.todayJap,
    required this.activeUsers,
    required this.countryCount,
    required this.popularMantras,
    required this.regionalStats,
    required this.globalCampaigns,
    required this.userContribution,
    required this.userWorkspaceContribution,
    required this.contributionShared,
  });

  final DashboardPeriod selectedPeriod;
  final int totalJap;
  final int todayJap;
  final int activeUsers;
  final int countryCount;
  final List<MantraStat> popularMantras;
  final List<RegionStat> regionalStats;
  final List<GlobalCampaignPreview> globalCampaigns;

  /// The signed-in member's own personal jap total for the selected period.
  final int userContribution;

  /// The signed-in member's approved workspace-campaign contributions for
  /// the selected period, across every workspace they belong to.
  final int userWorkspaceContribution;

  /// Local-only preference: whether the member has chosen to have their
  /// contribution counted toward the (sample) world total. There is no
  /// backend, so this never actually transmits anything — it only changes
  /// how the number is framed on screen.
  final bool contributionShared;
}
