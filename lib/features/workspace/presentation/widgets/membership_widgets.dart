import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../domain/membership_models.dart';
import '../../domain/workspace_models.dart';

String workspaceTypeLabel(AppLocalizations l10n, WorkspaceType type) =>
    switch (type) {
      WorkspaceType.mandir => l10n.mandir,
      WorkspaceType.sanstha => l10n.sanstha,
      WorkspaceType.trust => l10n.trust,
      WorkspaceType.ashram => l10n.ashram,
      WorkspaceType.group => l10n.group,
      WorkspaceType.family => l10n.family,
      WorkspaceType.other => l10n.other,
    };

IconData workspaceTypeIcon(WorkspaceType type) => switch (type) {
  WorkspaceType.mandir => Icons.temple_hindu_outlined,
  WorkspaceType.sanstha => Icons.account_balance_outlined,
  WorkspaceType.trust => Icons.volunteer_activism_outlined,
  WorkspaceType.ashram => Icons.cottage_outlined,
  WorkspaceType.group => Icons.groups_outlined,
  WorkspaceType.family => Icons.family_restroom_outlined,
  WorkspaceType.other => Icons.more_horiz_rounded,
};

String joiningModeLabel(AppLocalizations l10n, WorkspaceJoiningMode mode) =>
    switch (mode) {
      WorkspaceJoiningMode.autoEntry => l10n.autoEntry,
      WorkspaceJoiningMode.adminApproval => l10n.adminApproval,
      WorkspaceJoiningMode.inviteOnly => l10n.inviteOnly,
    };

String memberRoleLabel(AppLocalizations l10n, WorkspaceRole role) =>
    switch (role) {
      WorkspaceRole.owner => l10n.owner,
      WorkspaceRole.admin => l10n.admin,
      WorkspaceRole.moderator => l10n.moderator,
      WorkspaceRole.member => l10n.member,
    };

String memberStatusLabel(AppLocalizations l10n, WorkspaceMemberStatus status) =>
    switch (status) {
      WorkspaceMemberStatus.active => l10n.active,
      WorkspaceMemberStatus.pending => l10n.pending,
      WorkspaceMemberStatus.invited => l10n.invitedTitle,
      WorkspaceMemberStatus.suspended => l10n.suspended,
      WorkspaceMemberStatus.rejected => l10n.rejected,
      WorkspaceMemberStatus.removed => l10n.removed,
    };

String invitationTypeLabel(
  AppLocalizations l10n,
  InvitationIdentifierType type,
) => switch (type) {
  InvitationIdentifierType.email => l10n.email,
  InvitationIdentifierType.mobile => l10n.mobile,
  InvitationIdentifierType.username => l10n.username,
};

String shortDate(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/'
    '${value.month.toString().padLeft(2, '0')}/${value.year}';

/// Compact status pill used across member, request and invite lists.
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    this.tone = StatusTone.neutral,
    super.key,
  });

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (background, foreground) = switch (tone) {
      StatusTone.positive => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      StatusTone.warning => (
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      StatusTone.negative => (scheme.errorContainer, scheme.onErrorContainer),
      StatusTone.neutral => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: foreground),
      ),
    );
  }
}

enum StatusTone { neutral, positive, warning, negative }

StatusTone toneForMemberStatus(WorkspaceMemberStatus status) =>
    switch (status) {
      WorkspaceMemberStatus.active => StatusTone.positive,
      WorkspaceMemberStatus.pending ||
      WorkspaceMemberStatus.invited => StatusTone.warning,
      WorkspaceMemberStatus.suspended ||
      WorkspaceMemberStatus.rejected ||
      WorkspaceMemberStatus.removed => StatusTone.negative,
    };

/// Initials avatar that falls back gracefully when no image is stored.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({
    required this.name,
    this.imagePath,
    this.radius = 20,
    super.key,
  });

  final String name;
  final String? imagePath;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: FileImage(File(path)),
      );
    }
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? 'DM'
        : parts.take(2).map((part) => part[0].toUpperCase()).join();
    return CircleAvatar(
      radius: radius,
      child: Text(initials, style: TextStyle(fontSize: radius * 0.7)),
    );
  }
}

/// Compact workspace card shown before joining. Only public fields appear.
class WorkspaceJoinPreview extends StatelessWidget {
  const WorkspaceJoinPreview({
    required this.workspace,
    required this.memberCount,
    this.japCount = 0,
    super.key,
  });

  final SpiritualWorkspace workspace;
  final int memberCount;
  final int japCount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final logo = workspace.logoPath;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MemberAvatar(name: workspace.name, imagePath: logo, radius: 26),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                workspace.name,
                style: theme.textTheme.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                [
                  workspaceTypeLabel(l10n, workspace.type),
                  if (workspace.city?.isNotEmpty ?? false) workspace.city!,
                ].join(' · '),
                style: theme.textTheme.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusChip(
                    label: joiningModeLabel(l10n, workspace.joiningMode),
                  ),
                  if (workspace.showMemberCount)
                    StatusChip(label: '$memberCount ${l10n.members}'),
                  if (workspace.showJapCount)
                    StatusChip(label: '$japCount ${l10n.japCount}'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
