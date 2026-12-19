import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/campaign_models.dart';
import '../providers/campaign_controller.dart';
import '../providers/workspace_controller.dart';
import '../providers/workspace_dashboard_controller.dart';
import 'widgets/campaign_widgets.dart';

class CampaignsScreen extends ConsumerWidget {
  const CampaignsScreen({required this.workspaceId, super.key});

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
    final canManage = canManageWorkspace(
      ref.watch(workspaceViewerRoleProvider(workspaceId)),
    );
    final state = ref.watch(campaignControllerProvider);
    final active = state.byStatus(workspaceId, CampaignStatus.active);
    final upcoming = state.byStatus(workspaceId, CampaignStatus.upcoming);
    // Draft, paused and cancelled campaigns live with the finished ones so
    // nothing an owner made can get lost between tabs.
    final closed = [
      for (final item in state.ofWorkspace(workspaceId))
        if (item.effectiveStatus != CampaignStatus.active &&
            item.effectiveStatus != CampaignStatus.upcoming)
          item,
    ];

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.campaigns),
          bottom: TabBar(
            tabs: [
              Tab(text: '${l10n.active} ${active.length}'),
              Tab(text: '${l10n.upcoming} ${upcoming.length}'),
              Tab(text: '${l10n.completed} ${closed.length}'),
            ],
          ),
        ),
        floatingActionButton: canManage
            ? FloatingActionButton.extended(
                onPressed: () =>
                    context.push('/workspaces/$workspaceId/campaigns/new'),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.createCampaign),
              )
            : null,
        body: SafeArea(
          child: TabBarView(
            children: [
              _CampaignList(
                workspaceId: workspaceId,
                campaigns: active,
                canManage: canManage,
              ),
              _CampaignList(
                workspaceId: workspaceId,
                campaigns: upcoming,
                canManage: canManage,
              ),
              _CampaignList(
                workspaceId: workspaceId,
                campaigns: closed,
                canManage: canManage,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CampaignList extends ConsumerWidget {
  const _CampaignList({
    required this.workspaceId,
    required this.campaigns,
    required this.canManage,
  });

  final String workspaceId;
  final List<JapCampaign> campaigns;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (campaigns.isEmpty) {
      return CompactEmptyState(
        icon: Icons.campaign_outlined,
        label: l10n.noCampaigns,
        action: canManage
            ? FilledButton.icon(
                onPressed: () =>
                    context.push('/workspaces/$workspaceId/campaigns/new'),
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.createCampaign),
              )
            : null,
      );
    }
    final state = ref.watch(campaignControllerProvider);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
      itemCount: campaigns.length,
      itemBuilder: (context, index) {
        final campaign = campaigns[index];
        return CampaignCard(
          campaign: campaign,
          total: state.approvedTotal(campaign.id),
          contributors: state.contributorCount(campaign.id),
          onTap: () =>
              context.push('/workspaces/$workspaceId/campaigns/${campaign.id}'),
        );
      },
    );
  }
}
