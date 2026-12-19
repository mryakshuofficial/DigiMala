import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../../history/domain/jap_history_models.dart';
import '../../mala/providers/mala_controller.dart';
import '../domain/campaign_models.dart';
import '../providers/campaign_controller.dart';
import '../providers/mala_session_context_controller.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../providers/workspace_dashboard_controller.dart';
import 'widgets/campaign_widgets.dart';
import 'widgets/membership_widgets.dart';

class CampaignDetailScreen extends ConsumerWidget {
  const CampaignDetailScreen({
    required this.workspaceId,
    required this.campaignId,
    super.key,
  });

  final String workspaceId;
  final String campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    final state = ref.watch(campaignControllerProvider);
    final campaign = state.byId(campaignId);
    if (workspace == null || campaign == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final role = ref.watch(workspaceViewerRoleProvider(workspaceId));
    final canManage = canManageWorkspace(role);
    final identity = ref.watch(currentMemberIdentityProvider);
    final status = campaign.effectiveStatus;
    final total = state.approvedTotal(campaignId);
    final mine = identity == null
        ? 0
        : state.memberTotal(campaignId, identity.userId);
    final rows = campaign.leaderboardEnabled
        ? ref.watch(
            workspaceContributorsProvider((
              workspaceId: workspaceId,
              period: DashboardPeriod.all,
              campaignId: campaignId,
              anonymousLabel: l10n.anonymous,
            )),
          )
        : const <ContributorRow>[];
    // Only an active member may add jap to a campaign.
    final canContribute = role != null && campaign.acceptsContributions;

    return Scaffold(
      appBar: AppBar(
        title: Text(campaign.name, overflow: TextOverflow.ellipsis),
        actions: [
          if (canManage)
            PopupMenuButton<String>(
              onSelected: (value) =>
                  _handleAction(context, ref, campaign, value),
              itemBuilder: (menuContext) => [
                if (campaign.isEditable)
                  PopupMenuItem(value: 'edit', child: Text(l10n.change)),
                if (campaign.isDraft)
                  PopupMenuItem(value: 'publish', child: Text(l10n.publish)),
                if (status == CampaignStatus.active)
                  PopupMenuItem(value: 'pause', child: Text(l10n.pauseLabel)),
                if (campaign.status == CampaignStatus.paused)
                  PopupMenuItem(value: 'resume', child: Text(l10n.resumeLabel)),
                if (!campaign.isClosed && !campaign.isDraft)
                  PopupMenuItem(
                    value: 'complete',
                    child: Text(l10n.completeCampaign),
                  ),
                if (!campaign.isClosed)
                  PopupMenuItem(
                    value: 'cancel',
                    child: Text(l10n.cancelCampaign),
                  ),
                if (campaign.isDraft)
                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    workspace.name,
                    style: theme.textTheme.bodyMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StatusChip(
                  label: campaignStatusLabel(l10n, status),
                  tone: campaignStatusTone(status),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${campaign.japName} · ${shortDate(campaign.startAt)} - ${shortDate(campaign.endAt)}',
              style: theme.textTheme.bodySmall,
            ),
            if (campaign.description != null) ...[
              const SizedBox(height: 6),
              Text(campaign.description!, style: theme.textTheme.bodyMedium),
            ],
            const SizedBox(height: 12),
            if (campaign.publicProgress || canManage)
              GroupProgressCard(
                title: l10n.groupGoal,
                completed: total,
                target: campaign.groupTarget,
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    icon: Icons.groups_rounded,
                    value: '${state.contributorCount(campaignId)}',
                    label: l10n.contributors,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    icon: Icons.self_improvement_rounded,
                    value: formatCount(mine),
                    label: l10n.contribution,
                  ),
                ),
              ],
            ),
            if (campaign.individualTarget != null) ...[
              const SizedBox(height: 10),
              GroupProgressCard(
                title: l10n.individualGoal,
                completed: mine,
                target: campaign.individualTarget!,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: canContribute
                          ? () => _startJap(context, ref, campaign)
                          : null,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.startJap),
                    ),
                  ),
                ),
                if (campaign.manualEntryAllowed || canManage) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: canContribute
                            ? () => _contribute(context, ref, campaign)
                            : null,
                        icon: const Icon(Icons.add_rounded),
                        label: Text(l10n.contribute),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            if (role == null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.loginRequired,
                  style: theme.textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 16),
            if (campaign.leaderboardEnabled) ...[
              Text(l10n.contributors, style: theme.textTheme.titleMedium),
              const SizedBox(height: 6),
              if (rows.isEmpty)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.self_improvement_rounded),
                    title: Text(l10n.noContributions),
                  ),
                )
              else
                for (final row in rows.take(10)) ContributorTile(row: row),
            ],
          ],
        ),
      ),
    );
  }

  void _startJap(BuildContext context, WidgetRef ref, JapCampaign campaign) {
    // Reuses the existing Mala screen: the campaign only preselects the jap
    // and marks where the finished session should be counted.
    ref.read(malaControllerProvider.notifier).selectJap(campaign.japId);
    ref
        .read(malaSessionContextProvider.notifier)
        .selectCampaign(campaign.workspaceId, campaign.id);
    context.go('/mala');
  }

  Future<void> _contribute(
    BuildContext context,
    WidgetRef ref,
    JapCampaign campaign,
  ) async {
    final l10n = context.l10n;
    final identity = ref.read(currentMemberIdentityProvider);
    if (identity == null) return;
    final japController = TextEditingController();
    final malaController = TextEditingController();
    final noteController = TextEditingController();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.contribute,
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: japController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                labelText: l10n.japCountLabel,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: malaController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.malas,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: noteController,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: l10n.note,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 6),
            FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(true),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    final japCount = int.tryParse(japController.text.trim()) ?? 0;
    final malas = int.tryParse(malaController.text.trim()) ?? 0;
    final note = noteController.text;
    japController.dispose();
    malaController.dispose();
    noteController.dispose();
    if (saved != true || !context.mounted) return;

    final contribution = ref
        .read(campaignControllerProvider.notifier)
        .addManualContribution(
          workspaceId: campaign.workspaceId,
          memberId: identity.userId,
          japCount: japCount,
          completedMalas: malas < 0 ? 0 : malas,
          contributedAt: DateTime.now(),
          isAnonymous: ref
              .read(workspaceDashboardControllerProvider)
              .settingsFor(campaign.workspaceId)
              .isAnonymousFor(identity.userId),
          campaignId: campaign.id,
          note: note,
        );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          contribution == null
              ? l10n.enterValidDetails
              : contribution.isPending
              ? l10n.pending
              : l10n.saved,
        ),
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    JapCampaign campaign,
    String action,
  ) async {
    final l10n = context.l10n;
    final controller = ref.read(campaignControllerProvider.notifier);
    switch (action) {
      case 'edit':
        context.push(
          '/workspaces/${campaign.workspaceId}/campaigns/${campaign.id}/edit',
        );
      case 'publish':
        controller.publish(campaign.id);
      case 'pause':
        controller.setStatus(campaign.id, CampaignStatus.paused);
      case 'resume':
        controller.setStatus(campaign.id, CampaignStatus.active);
      case 'complete':
        if (await _confirmSheet(context, l10n.completeCampaign)) {
          controller.setStatus(campaign.id, CampaignStatus.completed);
        }
      case 'cancel':
        if (await _confirmSheet(context, l10n.cancelCampaign)) {
          controller.setStatus(campaign.id, CampaignStatus.cancelled);
        }
      case 'delete':
        if (await _confirmSheet(context, l10n.delete)) {
          controller.deleteDraft(campaign.id);
          if (context.mounted) Navigator.of(context).maybePop();
        }
    }
  }
}

/// Short confirmation sheet used by the owner campaign actions.
Future<bool> _confirmSheet(BuildContext context, String title) async {
  final l10n = context.l10n;
  final result = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(sheetContext).textTheme.titleMedium),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(false),
                    child: Text(l10n.cancel),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    child: Text(l10n.confirm),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return result ?? false;
}
