import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../../history/domain/jap_history_models.dart';
import '../domain/campaign_models.dart';
import '../domain/workspace_models.dart';
import '../providers/campaign_controller.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../services/workspace_permission_service.dart';
import '../providers/workspace_dashboard_controller.dart';
import 'widgets/campaign_widgets.dart';
import 'widgets/membership_widgets.dart';

/// The "Our" tab of the Dashboard. Everything shown belongs to the currently
/// selected workspace; personal mode never shows workspace numbers.
class OurDashboardView extends ConsumerStatefulWidget {
  const OurDashboardView({super.key});

  @override
  ConsumerState<OurDashboardView> createState() => _OurDashboardViewState();
}

class _OurDashboardViewState extends ConsumerState<OurDashboardView> {
  var _period = DashboardPeriod.today;

  @override
  Widget build(BuildContext context) {
    final workspace = ref.watch(workspaceControllerProvider).selectedWorkspace;
    if (workspace == null) return const _WorkspaceRequiredCard();
    return _WorkspaceDashboard(
      workspace: workspace,
      period: _period,
      onPeriodChanged: (value) => setState(() => _period = value),
    );
  }
}

class _WorkspaceRequiredCard extends StatelessWidget {
  const _WorkspaceRequiredCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            const Icon(Icons.groups_rounded, size: 42),
            const SizedBox(height: 10),
            Text(
              l10n.workspaceRequired,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push('/home/workspace'),
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(l10n.selectWorkspace),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => context.push('/home/join'),
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(l10n.join),
                ),
                TextButton.icon(
                  onPressed: () => context.push('/workspaces/create'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.create),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceDashboard extends ConsumerWidget {
  const _WorkspaceDashboard({
    required this.workspace,
    required this.period,
    required this.onPeriodChanged,
  });

  final SpiritualWorkspace workspace;
  final DashboardPeriod period;
  final ValueChanged<DashboardPeriod> onPeriodChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final id = workspace.id;
    final role = ref.watch(workspaceViewerRoleProvider(id));
    final canManage = canManageWorkspace(role);
    final stats = ref.watch(
      workspaceStatisticsProvider((workspaceId: id, period: period)),
    );
    final dashboard = ref.watch(workspaceDashboardControllerProvider);
    final settings = dashboard.settingsFor(id);
    final campaigns = ref.watch(campaignControllerProvider);
    final identity = ref.watch(currentMemberIdentityProvider);
    final rows = ref.watch(
      workspaceContributorsProvider((
        workspaceId: id,
        period: period,
        campaignId: null,
        anonymousLabel: l10n.anonymous,
      )),
    );
    final activities = dashboard.activitiesOf(id);
    final activeCampaigns = campaigns.activeOf(id);
    ContributorRow? myRow;
    for (final row in rows) {
      if (row.isCurrentUser) {
        myRow = row;
        break;
      }
    }

    // The settings screen is owner-only (it writes workspace fields directly
    // with no permission check of its own), so the header's gear icon must
    // use that narrower check rather than the owner+admin canManage used for
    // everything else on this dashboard.
    final canManageSettings = ref
        .watch(workspaceAccessProvider(id))
        .canManageSettings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          workspace: workspace,
          role: role,
          canManageSettings: canManageSettings,
          canOpenAdmin: canManage,
        ),
        const SizedBox(height: 12),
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
            selected: {period},
            onSelectionChanged: (value) => onPeriodChanged(value.first),
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.7,
          children: [
            StatTile(
              icon: Icons.groups_rounded,
              value: '${stats.activeMembers}',
              label: l10n.membersTitle,
              onTap: () => context.push('/workspaces/$id/members'),
            ),
            StatTile(
              icon: Icons.bolt_rounded,
              value: '${stats.activeToday}',
              label: l10n.activeToday,
            ),
            StatTile(
              icon: Icons.today_rounded,
              value: formatCount(stats.todayJap),
              label: l10n.todayJap,
            ),
            StatTile(
              icon: Icons.touch_app_rounded,
              value: formatCount(stats.periodJap),
              label: l10n.totalJap,
            ),
            StatTile(
              icon: Icons.pending_actions_rounded,
              value: '${stats.pendingRequests}',
              label: l10n.requestsTitle,
              onTap: canManage
                  ? () => context.push('/workspaces/$id/members')
                  : null,
            ),
            StatTile(
              icon: Icons.campaign_rounded,
              value: '${stats.activeCampaigns}',
              label: l10n.campaigns,
              onTap: () => context.push('/workspaces/$id/campaigns'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GroupProgressCard(
          title: l10n.groupTargetLabel,
          completed: stats.totalJap,
          target: stats.groupTarget,
          onEdit: canManage
              ? () => _editTarget(context, ref, id, stats.groupTarget)
              : null,
          onReset: canManage ? () => _resetTarget(context, ref, id) : null,
        ),
        if (canManage && stats.pendingApprovals > 0) ...[
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.fact_check_outlined),
              title: Text(l10n.approvals),
              trailing: StatusChip(
                label: '${stats.pendingApprovals}',
                tone: StatusTone.warning,
              ),
              onTap: () => context.push('/workspaces/$id/approvals'),
            ),
          ),
        ],
        const SizedBox(height: 14),
        _SectionHeader(
          title: l10n.campaigns,
          actionLabel: l10n.view,
          onAction: () => context.push('/workspaces/$id/campaigns'),
        ),
        if (activeCampaigns.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.campaign_outlined),
              title: Text(l10n.noCampaigns),
              trailing: canManage ? const Icon(Icons.add_rounded) : null,
              onTap: canManage
                  ? () => context.push('/workspaces/$id/campaigns/new')
                  : null,
            ),
          )
        else
          for (final campaign in activeCampaigns.take(2))
            CampaignCard(
              campaign: campaign,
              total: campaigns.approvedTotal(campaign.id),
              contributors: campaigns.contributorCount(campaign.id),
              onTap: () =>
                  context.push('/workspaces/$id/campaigns/${campaign.id}'),
            ),
        const SizedBox(height: 14),
        _SectionHeader(title: l10n.contributors),
        if (!settings.showLeaderboard)
          Card(
            child: ListTile(
              leading: const Icon(Icons.visibility_off_outlined),
              title: Text(l10n.participation),
              subtitle: Text('${stats.contributors} · ${l10n.contributors}'),
            ),
          )
        else if (rows.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.self_improvement_rounded),
              title: Text(l10n.noContributions),
            ),
          )
        else ...[
          if (myRow != null)
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: ListTile(
                leading: const Icon(Icons.person_pin_circle_outlined),
                title: Text(l10n.yourRank),
                trailing: Text(
                  '#${myRow.rank}',
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: rows.length > 10 ? 10 : rows.length,
            itemBuilder: (context, index) => ContributorTile(row: rows[index]),
          ),
        ],
        if (identity != null && settings.allowAnonymous) ...[
          const SizedBox(height: 4),
          Card(
            child: SwitchListTile(
              secondary: const Icon(Icons.visibility_off_outlined),
              title: Text(l10n.anonymous),
              value: settings.isAnonymousFor(identity.userId),
              onChanged: (value) => ref
                  .read(workspaceDashboardControllerProvider.notifier)
                  .setAnonymousPreference(id, identity.userId, value),
            ),
          ),
        ],
        const SizedBox(height: 14),
        _SectionHeader(title: l10n.recentActivity),
        if (activities.isEmpty)
          Card(
            child: ListTile(
              leading: const Icon(Icons.history_rounded),
              title: Text(l10n.noActivityYet),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (final activity in activities)
                  ListTile(
                    dense: true,
                    leading: Icon(activityIcon(activity.type)),
                    title: Text(
                      activity.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      shortAgo(activity.createdAt),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _editTarget(
    BuildContext context,
    WidgetRef ref,
    String workspaceId,
    int current,
  ) async {
    final result = await showTargetSheet(context, current);
    if (result != null) {
      ref
          .read(workspaceDashboardControllerProvider.notifier)
          .setTarget(workspaceId, result);
    }
  }

  Future<void> _resetTarget(
    BuildContext context,
    WidgetRef ref,
    String workspaceId,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.resetTargetQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      ref
          .read(workspaceDashboardControllerProvider.notifier)
          .resetTarget(workspaceId);
    }
  }
}

/// Preset-driven target picker shared by the dashboard and campaign form.
Future<int?> showTargetSheet(BuildContext context, int current) async {
  final custom = TextEditingController(
    text: workspaceTargetPresets.contains(current) ? '' : '$current',
  );
  var selected = workspaceTargetPresets.contains(current) ? current : -1;
  final result = await showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                sheetContext.l10n.editTarget,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in [...workspaceTargetPresets, -1])
                    ChoiceChip(
                      label: Text(
                        value == -1
                            ? sheetContext.l10n.custom
                            : formatCount(value),
                      ),
                      selected: selected == value,
                      onSelected: (_) => setSheetState(() => selected = value),
                    ),
                ],
              ),
              if (selected == -1) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: custom,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: sheetContext.l10n.groupGoal,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () {
                  final value = selected == -1
                      ? int.tryParse(custom.text.trim())
                      : selected;
                  if (value != null && value > 0) {
                    Navigator.of(sheetContext).pop(value);
                  }
                },
                child: Text(sheetContext.l10n.save),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  custom.dispose();
  return result;
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.workspace,
    required this.role,
    required this.canManageSettings,
    required this.canOpenAdmin,
  });

  final SpiritualWorkspace workspace;
  final WorkspaceRole? role;
  final bool canManageSettings;
  final bool canOpenAdmin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        child: Row(
          children: [
            MemberAvatar(
              name: workspace.name,
              imagePath: workspace.logoPath,
              radius: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workspace.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    spacing: 6,
                    children: [
                      StatusChip(
                        label: workspaceTypeLabel(l10n, workspace.type),
                      ),
                      if (role != null)
                        StatusChip(
                          label: memberRoleLabel(l10n, role!),
                          tone: StatusTone.positive,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.selectWorkspace,
              onPressed: () => context.push('/home/workspace'),
              icon: const Icon(Icons.swap_horiz_rounded),
            ),
            if (canManageSettings)
              IconButton(
                tooltip: l10n.workspaceSettings,
                onPressed: () =>
                    context.push('/workspaces/${workspace.id}/settings'),
                icon: const Icon(Icons.settings_outlined),
              ),
            if (canOpenAdmin)
              IconButton(
                tooltip: l10n.workspaceAdmin,
                onPressed: () =>
                    context.push('/workspaces/${workspace.id}/admin'),
                icon: const Icon(Icons.admin_panel_settings_outlined),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    ),
  );
}
