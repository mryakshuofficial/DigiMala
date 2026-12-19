import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../../events/presentation/widgets/event_widgets.dart';
import '../../events/providers/event_controller.dart';
import '../../history/domain/jap_history_models.dart';
import '../providers/campaign_controller.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../providers/workspace_dashboard_controller.dart';
import '../services/workspace_permission_service.dart';
import '../services/workspace_share_service.dart';
import 'our_dashboard_view.dart';
import 'widgets/add_member_sheet.dart';
import 'widgets/campaign_widgets.dart';
import 'widgets/membership_widgets.dart';

class WorkspaceHomeScreen extends ConsumerWidget {
  const WorkspaceHomeScreen({required this.workspaceId, super.key});
  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final membership = ref.watch(membershipControllerProvider);
    final identity = ref.watch(currentMemberIdentityProvider);
    final viewerId = identity?.userId ?? workspace.ownerId;
    final viewerRole = ref.watch(workspaceViewerRoleProvider(workspaceId));
    final canManage = canManageWorkspace(viewerRole);
    final canManageSettings = ref
        .watch(workspaceAccessProvider(workspaceId))
        .canManageSettings;

    final stats = ref.watch(
      workspaceStatisticsProvider((
        workspaceId: workspaceId,
        period: DashboardPeriod.today,
      )),
    );
    final campaignState = ref.watch(campaignControllerProvider);
    final activeCampaigns = campaignState.activeOf(workspaceId);
    final activities = ref
        .watch(workspaceDashboardControllerProvider)
        .activitiesOf(workspaceId, limit: 4);
    final eventState = ref.watch(eventControllerProvider);
    final nextEvent = eventState.nextEventOf(workspaceId);
    final upcomingEventCount = eventState.upcomingCountOf(workspaceId);
    final canManageEvents = ref
        .watch(workspaceAccessProvider(workspaceId))
        .can(WorkspacePermission.manageEvents);

    final memberCount = stats.activeMembers;
    final pendingCount = stats.pendingRequests;
    final invitedCount = membership.pendingInvitationsOf(workspaceId).length;

    final cover = workspace.coverImagePath;
    final logo = workspace.logoPath;
    return Scaffold(
      appBar: AppBar(
        title: Text(workspace.name),
        actions: [
          IconButton(
            tooltip: l10n.share,
            onPressed: () => WorkspaceShareService.share(workspace),
            icon: const Icon(Icons.share_rounded),
          ),
          if (canManageSettings)
            IconButton(
              tooltip: l10n.workspaceSettings,
              onPressed: () =>
                  context.push('/workspaces/$workspaceId/settings'),
              icon: const Icon(Icons.settings_outlined),
            ),
          if (canManage)
            IconButton(
              tooltip: l10n.workspaceAdmin,
              onPressed: () => context.push('/workspaces/$workspaceId/admin'),
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            if (cover != null && File(cover).existsSync())
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(File(cover), height: 150, fit: BoxFit.cover),
              ),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundImage: logo != null && File(logo).existsSync()
                      ? FileImage(File(logo))
                      : null,
                  child: logo == null || !File(logo).existsSync()
                      ? const Icon(Icons.account_tree_rounded)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workspace.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(workspaceTypeLabel(l10n, workspace.type)),
                      const SizedBox(height: 4),
                      if (viewerRole != null)
                        StatusChip(
                          label: memberRoleLabel(l10n, viewerRole),
                          tone: StatusTone.positive,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Metric(
                    icon: Icons.groups_rounded,
                    value: '$memberCount',
                    label: l10n.membersTitle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Metric(
                    icon: Icons.touch_app_rounded,
                    value: formatCount(stats.todayJap),
                    label: l10n.todayJap,
                  ),
                ),
              ],
            ),
            if (canManage) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _Metric(
                      icon: Icons.pending_actions_rounded,
                      value: '$pendingCount',
                      label: l10n.requestsTitle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Metric(
                      icon: Icons.mark_email_unread_outlined,
                      value: '$invitedCount',
                      label: l10n.invitedTitle,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            GroupProgressCard(
              title: l10n.groupTargetLabel,
              completed: stats.totalJap,
              target: stats.groupTarget,
              onEdit: canManage
                  ? () async {
                      final value = await showTargetSheet(
                        context,
                        stats.groupTarget,
                      );
                      if (value != null) {
                        ref
                            .read(workspaceDashboardControllerProvider.notifier)
                            .setTarget(workspaceId, value);
                      }
                    }
                  : null,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.campaigns,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      context.push('/workspaces/$workspaceId/campaigns'),
                  child: Text(l10n.view),
                ),
              ],
            ),
            if (activeCampaigns.isEmpty)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.campaign_outlined),
                  title: Text(l10n.noCampaigns),
                  trailing: canManage ? const Icon(Icons.add_rounded) : null,
                  onTap: canManage
                      ? () => context.push(
                          '/workspaces/$workspaceId/campaigns/new',
                        )
                      : null,
                ),
              )
            else
              for (final campaign in activeCampaigns.take(2))
                CampaignCard(
                  campaign: campaign,
                  total: campaignState.approvedTotal(campaign.id),
                  contributors: campaignState.contributorCount(campaign.id),
                  onTap: () => context.push(
                    '/workspaces/$workspaceId/campaigns/${campaign.id}',
                  ),
                ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.events,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (upcomingEventCount > 0)
                  StatusChip(label: '$upcomingEventCount'),
                TextButton(
                  onPressed: () =>
                      context.push('/workspaces/$workspaceId/events'),
                  child: Text(l10n.view),
                ),
              ],
            ),
            if (nextEvent == null)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.event_outlined),
                  title: Text(l10n.noEvents),
                  trailing: canManageEvents
                      ? const Icon(Icons.add_rounded)
                      : null,
                  onTap: canManageEvents
                      ? () =>
                            context.push('/workspaces/$workspaceId/events/new')
                      : null,
                ),
              )
            else
              EventCard(
                event: nextEvent,
                onTap: () => context.push(
                  '/workspaces/$workspaceId/events/${nextEvent.id}',
                ),
              ),
            if (canManage && stats.pendingApprovals > 0)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.fact_check_outlined),
                  title: Text(l10n.approvals),
                  trailing: StatusChip(
                    label: '${stats.pendingApprovals}',
                    tone: StatusTone.warning,
                  ),
                  onTap: () =>
                      context.push('/workspaces/$workspaceId/approvals'),
                ),
              ),
            if (activities.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                l10n.recentActivity,
                style: Theme.of(context).textTheme.titleMedium,
              ),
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
                        trailing: Text(shortAgo(activity.createdAt)),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.groups_outlined),
                  label: Text(l10n.membersTitle),
                  onPressed: () =>
                      context.push('/workspaces/$workspaceId/members'),
                ),
                if (canManage) ...[
                  ActionChip(
                    avatar: const Icon(Icons.pending_actions_outlined),
                    label: Text(l10n.requestsTitle),
                    onPressed: () =>
                        context.push('/workspaces/$workspaceId/members'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.person_add_alt_outlined),
                    label: Text(l10n.addMember),
                    onPressed: () => showAddMemberSheet(
                      context: context,
                      workspaceId: workspaceId,
                      createdBy: viewerId,
                    ),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.playlist_add_rounded),
                    label: Text(l10n.bulkAdd),
                    onPressed: () =>
                        context.push('/workspaces/$workspaceId/members/bulk'),
                  ),
                ],
                ActionChip(
                  avatar: const Icon(Icons.campaign_outlined),
                  label: Text(l10n.campaigns),
                  onPressed: () =>
                      context.push('/workspaces/$workspaceId/campaigns'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.event_outlined),
                  label: Text(l10n.events),
                  onPressed: () =>
                      context.push('/workspaces/$workspaceId/events'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.menu_book_outlined),
                  label: Text(l10n.library),
                  onPressed: () => context.push('/library'),
                ),
                ActionChip(
                  avatar: const Icon(Icons.pin_outlined),
                  label: Text(l10n.copyCode),
                  // Copies directly rather than opening Settings, which is
                  // now owner-only — every member can still copy the code.
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: workspace.code));
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Icon(icon),
          const SizedBox(height: 6),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}
