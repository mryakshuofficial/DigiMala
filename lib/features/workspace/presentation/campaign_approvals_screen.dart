import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/campaign_models.dart';
import '../providers/campaign_controller.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../providers/workspace_dashboard_controller.dart';
import 'widgets/campaign_widgets.dart';
import 'widgets/membership_widgets.dart';

/// Owner and admin review queue for pending contributions.
class CampaignApprovalsScreen extends ConsumerWidget {
  const CampaignApprovalsScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    final role = ref.watch(workspaceViewerRoleProvider(workspaceId));
    if (workspace == null || !canManageWorkspace(role)) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.approvals)),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final state = ref.watch(campaignControllerProvider);
    final membership = ref.watch(membershipControllerProvider);
    final identity = ref.watch(currentMemberIdentityProvider);
    final reviewerId = identity?.userId ?? workspace.ownerId;
    final pending = state.pendingOf(workspaceId);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.approvals)),
      body: SafeArea(
        child: pending.isEmpty
            ? CompactEmptyState(
                icon: Icons.fact_check_outlined,
                label: l10n.noRequests,
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
                itemCount: pending.length,
                itemBuilder: (context, index) {
                  final item = pending[index];
                  final member = membership.memberOf(
                    workspaceId,
                    item.memberId,
                  );
                  final campaign = state.byId(item.campaignId);
                  return _ApprovalCard(
                    contribution: item,
                    memberName: member?.displayName ?? item.memberId,
                    campaignName: campaign?.name,
                    onApprove: () => ref
                        .read(campaignControllerProvider.notifier)
                        .approveContribution(item.id, reviewerId: reviewerId),
                    onReject: () => _reject(context, ref, item.id, reviewerId),
                  );
                },
              ),
      ),
    );
  }

  Future<void> _reject(
    BuildContext context,
    WidgetRef ref,
    String contributionId,
    String reviewerId,
  ) async {
    final l10n = context.l10n;
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.reject),
        content: TextField(
          controller: reasonController,
          maxLength: 120,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: l10n.reason,
            border: const OutlineInputBorder(),
          ),
        ),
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
          .read(campaignControllerProvider.notifier)
          .rejectContribution(
            contributionId,
            reviewerId: reviewerId,
            reason: reasonController.text,
          );
    }
    reasonController.dispose();
  }
}

class _ApprovalCard extends StatelessWidget {
  const _ApprovalCard({
    required this.contribution,
    required this.memberName,
    required this.campaignName,
    required this.onApprove,
    required this.onReject,
  });

  final CampaignContribution contribution;
  final String memberName;
  final String? campaignName;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MemberAvatar(name: memberName, radius: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        memberName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        '${campaignName ?? l10n.workspaceMode} · ${shortDate(contribution.contributedAt)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  formatCount(contribution.japCount),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                StatusChip(
                  label: contributionSourceLabel(l10n, contribution.source),
                ),
                if (contribution.completedMalas > 0)
                  StatusChip(
                    label: '${contribution.completedMalas} ${l10n.malas}',
                  ),
                if (contribution.note != null)
                  StatusChip(label: contribution.note!),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onReject, child: Text(l10n.reject)),
                const SizedBox(width: 6),
                FilledButton(onPressed: onApprove, child: Text(l10n.approve)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
