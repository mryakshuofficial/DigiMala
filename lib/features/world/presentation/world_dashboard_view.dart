import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../../history/domain/jap_history_models.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show StatTile, formatCount;
import '../../workspace/presentation/widgets/membership_widgets.dart'
    show StatusChip, StatusTone;
import '../providers/world_dashboard_controller.dart';

/// The "World" tab of the Dashboard. All aggregate figures are local sample
/// data shaped like a future backend response — see
/// `world_dashboard_controller.dart` for exactly where that boundary is.
class WorldDashboardView extends ConsumerStatefulWidget {
  const WorldDashboardView({super.key});

  @override
  ConsumerState<WorldDashboardView> createState() => _WorldDashboardViewState();
}

class _WorldDashboardViewState extends ConsumerState<WorldDashboardView> {
  var _period = DashboardPeriod.today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = ref.watch(worldDashboardProvider(_period));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<DashboardPeriod>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: DashboardPeriod.today,
                label: Text(l10n.today),
              ),
              ButtonSegment(
                value: DashboardPeriod.sevenDays,
                label: Text(l10n.sevenDays),
              ),
              ButtonSegment(
                value: DashboardPeriod.thirtyDays,
                label: Text(l10n.thirtyDays),
              ),
              ButtonSegment(value: DashboardPeriod.all, label: Text(l10n.all)),
            ],
            selected: {_period},
            onSelectionChanged: (value) =>
                setState(() => _period = value.first),
          ),
        ),
        const SizedBox(height: 12),
        Text(l10n.globalProgress, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            StatTile(
              icon: Icons.public_rounded,
              value: formatCount(state.totalJap),
              label: l10n.totalJap,
            ),
            StatTile(
              icon: Icons.today_rounded,
              value: formatCount(state.todayJap),
              label: l10n.japToday,
            ),
            StatTile(
              icon: Icons.groups_rounded,
              value: formatCount(state.activeUsers),
              label: l10n.activeUsers,
            ),
            StatTile(
              icon: Icons.flag_circle_outlined,
              value: '${state.countryCount}',
              label: l10n.countries,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l10n.popularMantras, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (final mantra in state.popularMantras)
                  _ShareRow(
                    label: mantra.name,
                    value: formatCount(mantra.japCount),
                    share: mantra.share,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.countriesRegions, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              children: [
                for (final region in state.regionalStats)
                  _ShareRow(
                    label: region.name,
                    value: formatCount(region.japCount),
                    share: region.share,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.globalCampaigns, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        for (final campaign in state.globalCampaigns)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          campaign.name,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        Icons.groups_outlined,
                        size: 14,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        formatCount(campaign.contributors),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: campaign.progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${formatCount(campaign.totalJap)} / ${formatCount(campaign.targetJap)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 16),
        Text(l10n.yourContribution, style: theme.textTheme.titleMedium),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatCount(state.userContribution),
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    StatusChip(
                      label: state.contributionShared
                          ? l10n.publicLabel
                          : l10n.personal,
                      tone: state.contributionShared
                          ? StatusTone.positive
                          : StatusTone.neutral,
                    ),
                  ],
                ),
                if (state.userWorkspaceContribution > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${l10n.workspace}: ${formatCount(state.userWorkspaceContribution)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.contribution,
                    style: theme.textTheme.bodyMedium,
                  ),
                  subtitle: Text(
                    state.contributionShared ? l10n.publicLabel : l10n.personal,
                    style: theme.textTheme.bodySmall,
                  ),
                  value: state.contributionShared,
                  onChanged: (value) => ref
                      .read(worldContributionSharedProvider.notifier)
                      .set(value),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.label,
    required this.value,
    required this.share,
  });

  final String label;
  final String value;
  final double share;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 3),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(value: share, minHeight: 5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(value, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
