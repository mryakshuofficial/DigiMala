import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../domain/campaign_models.dart';
import 'membership_widgets.dart';

String formatCount(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);

String campaignStatusLabel(AppLocalizations l10n, CampaignStatus status) =>
    switch (status) {
      CampaignStatus.draft => l10n.draft,
      CampaignStatus.upcoming => l10n.upcoming,
      CampaignStatus.active => l10n.active,
      CampaignStatus.completed => l10n.completed,
      CampaignStatus.paused => l10n.paused,
      CampaignStatus.cancelled => l10n.cancelled,
    };

StatusTone campaignStatusTone(CampaignStatus status) => switch (status) {
  CampaignStatus.active => StatusTone.positive,
  CampaignStatus.upcoming || CampaignStatus.draft => StatusTone.warning,
  CampaignStatus.completed => StatusTone.neutral,
  CampaignStatus.paused || CampaignStatus.cancelled => StatusTone.negative,
};

String contributionTypeLabel(
  AppLocalizations l10n,
  CampaignContributionType type,
) => switch (type) {
  CampaignContributionType.anyJap => l10n.anyJap,
  CampaignContributionType.selectedJap => l10n.selectedJapOnly,
  CampaignContributionType.malaOnly => l10n.malaOnly,
};

String contributionSourceLabel(
  AppLocalizations l10n,
  ContributionSource source,
) => switch (source) {
  ContributionSource.malaSession => l10n.mala,
  ContributionSource.manualEntry => l10n.manualEntry,
  ContributionSource.adminEntry => l10n.admin,
};

IconData activityIcon(WorkspaceActivityType type) => switch (type) {
  WorkspaceActivityType.memberJoined => Icons.person_add_alt_rounded,
  WorkspaceActivityType.requestApproved => Icons.check_circle_outline_rounded,
  WorkspaceActivityType.campaignCreated => Icons.campaign_outlined,
  WorkspaceActivityType.targetReached => Icons.flag_rounded,
  WorkspaceActivityType.contribution => Icons.touch_app_rounded,
  WorkspaceActivityType.announcementCreated => Icons.campaign_rounded,
  WorkspaceActivityType.postApproved => Icons.task_alt_rounded,
  WorkspaceActivityType.postRejected => Icons.block_rounded,
  WorkspaceActivityType.commentAdded => Icons.mode_comment_outlined,
  WorkspaceActivityType.reportReceived => Icons.flag_outlined,
  WorkspaceActivityType.eventCreated => Icons.event_outlined,
  WorkspaceActivityType.registrationConfirmed => Icons.event_available_rounded,
  WorkspaceActivityType.eventStartingSoon =>
    Icons.notifications_active_outlined,
  WorkspaceActivityType.eventCancelled => Icons.event_busy_rounded,
  WorkspaceActivityType.eventUpdated => Icons.edit_calendar_outlined,
};

/// Very short relative time such as "2h" or "3d".
String shortAgo(DateTime value, [DateTime? clock]) {
  final diff = (clock ?? DateTime.now()).difference(value);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inHours < 1) return '${diff.inMinutes}m';
  if (diff.inDays < 1) return '${diff.inHours}h';
  if (diff.inDays < 30) return '${diff.inDays}d';
  return shortDate(value);
}

/// Compact number tile used across the workspace dashboard.
class StatTile extends StatelessWidget {
  const StatTile({
    required this.icon,
    required this.value,
    required this.label,
    this.onTap,
    super.key,
  });

  final IconData icon;
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    FittedBox(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Target card with a progress bar, completed and remaining amounts.
class GroupProgressCard extends StatelessWidget {
  const GroupProgressCard({
    required this.title,
    required this.completed,
    required this.target,
    this.onEdit,
    this.onReset,
    super.key,
  });

  final String title;
  final int completed;
  final int target;
  final VoidCallback? onEdit;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final progress = target <= 0
        ? 0.0
        : (completed / target).clamp(0, 1).toDouble();
    final remaining = (target - completed).clamp(0, target);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (onEdit != null)
                  IconButton(
                    tooltip: l10n.editTarget,
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
                if (onReset != null)
                  IconButton(
                    tooltip: l10n.resetTarget,
                    onPressed: onReset,
                    icon: const Icon(Icons.restart_alt_rounded),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(99),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${formatCount(completed)} / ${formatCount(target)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                StatusChip(
                  label: '${(progress * 100).round()}%',
                  tone: progress >= 1
                      ? StatusTone.positive
                      : StatusTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.remainingLabel} ${formatCount(remaining)}',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// One ranked contributor. Exact counts are replaced by a share percentage
/// when the workspace hides them.
class ContributorTile extends StatelessWidget {
  const ContributorTile({required this.row, super.key});

  final ContributorRow row;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      color: row.isCurrentUser
          ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '${row.rank}',
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(width: 6),
            MemberAvatar(name: row.displayName, radius: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    row.showExactCount
                        ? '${formatCount(row.japCount)} · ${row.completedMalas} ${l10n.malas}'
                        : '${(row.share * 100).round()}% · ${row.completedMalas} ${l10n.malas}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 52,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${(row.share * 100).round()}%',
                    style: theme.textTheme.labelLarge,
                  ),
                  if (row.individualProgress != null) ...[
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: row.individualProgress,
                      minHeight: 4,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact campaign row used in every campaign list.
class CampaignCard extends StatelessWidget {
  const CampaignCard({
    required this.campaign,
    required this.total,
    required this.contributors,
    required this.onTap,
    super.key,
  });

  final JapCampaign campaign;
  final int total;
  final int contributors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final status = campaign.effectiveStatus;
    final progress = campaign.groupTarget <= 0
        ? 0.0
        : (total / campaign.groupTarget).clamp(0, 1).toDouble();
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(
                    label: campaignStatusLabel(l10n, status),
                    tone: campaignStatusTone(status),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${campaign.japName} · ${shortDate(campaign.startAt)} - ${shortDate(campaign.endAt)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(99),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${formatCount(total)} / ${formatCount(campaign.groupTarget)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  Icon(
                    Icons.groups_outlined,
                    size: 15,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text('$contributors', style: theme.textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared empty state for campaign and contribution lists.
class CompactEmptyState extends StatelessWidget {
  const CompactEmptyState({
    required this.icon,
    required this.label,
    this.action,
    super.key,
  });

  final IconData icon;
  final String label;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42),
          const SizedBox(height: 8),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}
