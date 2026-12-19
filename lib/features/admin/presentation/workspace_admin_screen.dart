import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend_environment.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../l10n/localization_extensions.dart';
import '../../community/providers/community_controller.dart';
import '../../events/providers/event_controller.dart';
import '../../history/domain/jap_history_models.dart';
import '../../workspace/providers/campaign_controller.dart';
import '../../workspace/providers/membership_controller.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/providers/workspace_dashboard_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';

class WorkspaceAdminScreen extends ConsumerWidget {
  const WorkspaceAdminScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.workspaceAdmin)),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    if (!access.canManageMembers &&
        !access.canManageCampaigns &&
        !access.canViewReports &&
        !access.canManageSettings) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.workspaceAdmin)),
        body: Center(child: Text(l10n.notAllowed)),
      );
    }

    final stats = ref.watch(
      workspaceStatisticsProvider((
        workspaceId: workspaceId,
        period: DashboardPeriod.today,
      )),
    );
    final memberState = ref.watch(membershipControllerProvider);
    final campaigns = ref.watch(campaignControllerProvider);
    final events = ref.watch(eventControllerProvider);
    final community = ref.watch(communityControllerProvider);
    final backend = ref.watch(backendEnvironmentProvider);
    final syncState = ref.watch(syncControllerProvider);
    final pendingRequests = memberState.pendingRequestsOf(workspaceId).length;
    final activeCampaigns = campaigns.activeOf(workspaceId).length;
    final upcomingEvents = events.upcomingCountOf(workspaceId);
    final pendingModeration = community.moderationCount(workspaceId);
    final syncLabel = backend.mode == BackendMode.local
        ? l10n.localOnly
        : syncState.isSyncing
        ? l10n.syncing
        : syncState.hasPendingWork
        ? '${syncState.pendingCount + syncState.failedCount} ${l10n.pending}'
        : l10n.synced;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.workspaceAdmin),
        actions: [
          if (backend.canUseSupabase)
            IconButton(
              tooltip: l10n.retry,
              onPressed: () =>
                  ref.read(syncControllerProvider.notifier).syncNow(),
              icon: const Icon(Icons.sync_rounded),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Text(workspace.name, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          _CardGrid(
            children: [
              _MetricCard(
                label: l10n.membersTitle,
                value: '${stats.activeMembers + pendingRequests}',
              ),
              _MetricCard(
                label: l10n.activeMembers,
                value: '${stats.activeMembers}',
              ),
              _MetricCard(
                label: l10n.pendingRequests,
                value: '$pendingRequests',
              ),
              _MetricCard(label: l10n.todayJap, value: '${stats.todayJap}'),
              _MetricCard(label: l10n.totalJap, value: '${stats.totalJap}'),
              _MetricCard(
                label: l10n.activeCampaigns,
                value: '$activeCampaigns',
              ),
              _MetricCard(label: l10n.upcomingEvents, value: '$upcomingEvents'),
              _MetricCard(
                label: l10n.pendingModeration,
                value: '$pendingModeration',
              ),
              _MetricCard(label: l10n.syncStatus, value: syncLabel),
            ],
          ),
          const SizedBox(height: 18),
          _AdminTile(
            icon: Icons.groups_rounded,
            label: l10n.membersTitle,
            enabled: access.canManageMembers,
            onTap: () => context.push('/workspaces/$workspaceId/members'),
          ),
          _AdminTile(
            icon: Icons.how_to_reg_rounded,
            label: l10n.pendingRequests,
            enabled: access.canApproveMembers,
            onTap: () => context.push('/workspaces/$workspaceId/members'),
          ),
          _AdminTile(
            icon: Icons.admin_panel_settings_rounded,
            label: l10n.role,
            enabled: access.canChangeRoles,
            onTap: () => context.push('/workspaces/$workspaceId/members'),
          ),
          _AdminTile(
            icon: Icons.campaign_rounded,
            label: l10n.campaigns,
            enabled: access.canManageCampaigns,
            onTap: () => context.push('/workspaces/$workspaceId/campaigns'),
          ),
          _AdminTile(
            icon: Icons.forum_rounded,
            label: l10n.community,
            enabled: access.canModerateCommunity,
            onTap: () => context.push('/workspaces/$workspaceId/moderation'),
          ),
          _AdminTile(
            icon: Icons.event_rounded,
            label: l10n.events,
            enabled: access.can(WorkspacePermission.manageEvents),
            onTap: () => context.push('/workspaces/$workspaceId/events'),
          ),
          _AdminTile(
            icon: Icons.menu_book_rounded,
            label: l10n.library,
            enabled: access.can(WorkspacePermission.manageLibrary),
            onTap: () =>
                context.push('/workspaces/$workspaceId/library/manage'),
          ),
          _AdminTile(
            icon: Icons.notifications_active_rounded,
            label: l10n.notifications,
            enabled: access.canCreateAnnouncements,
            onTap: () => context.push('/notifications'),
          ),
          _AdminTile(
            icon: Icons.assessment_rounded,
            label: l10n.reports,
            enabled: access.canViewReports,
            onTap: () => context.push('/workspaces/$workspaceId/moderation'),
          ),
          _AdminTile(
            icon: Icons.settings_rounded,
            label: l10n.settings,
            enabled: access.canManageSettings,
            onTap: () => context.push('/workspaces/$workspaceId/settings'),
          ),
        ],
      ),
    );
  }
}

class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.8,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: children,
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  const _AdminTile({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        enabled: enabled,
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: enabled ? onTap : null,
      ),
    );
  }
}
