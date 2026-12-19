import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../../l10n/localization_extensions.dart';
import '../../../workspace/presentation/widgets/campaign_widgets.dart'
    show shortAgo;
import '../../../workspace/presentation/widgets/membership_widgets.dart';
import '../../domain/community_models.dart';

String postTypeLabel(AppLocalizations l10n, PostType type) => switch (type) {
  PostType.announcement => l10n.announcement,
  PostType.text => l10n.postLabel,
  PostType.photo => l10n.photoPost,
  PostType.quote => l10n.spiritualQuote,
  PostType.prayer => l10n.prayerRequest,
  PostType.event => l10n.eventUpdate,
};

IconData postTypeIcon(PostType type) => switch (type) {
  PostType.announcement => Icons.campaign_rounded,
  PostType.text => Icons.article_outlined,
  PostType.photo => Icons.photo_outlined,
  PostType.quote => Icons.format_quote_rounded,
  PostType.prayer => Icons.volunteer_activism_outlined,
  PostType.event => Icons.event_outlined,
};

String reactionLabel(AppLocalizations l10n, ReactionType type) =>
    switch (type) {
      ReactionType.like => l10n.likeLabel,
      ReactionType.pray => l10n.prayLabel,
      ReactionType.respect => l10n.respectLabel,
    };

IconData reactionIcon(ReactionType type) => switch (type) {
  ReactionType.like => Icons.thumb_up_outlined,
  ReactionType.pray => Icons.volunteer_activism_outlined,
  ReactionType.respect => Icons.self_improvement_outlined,
};

String reportReasonLabel(AppLocalizations l10n, ReportReason reason) =>
    switch (reason) {
      ReportReason.spam => l10n.spamLabel,
      ReportReason.inappropriate => l10n.inappropriate,
      ReportReason.misleading => l10n.misleading,
      ReportReason.other => l10n.other,
    };

String postApprovalLabel(AppLocalizations l10n, PostApprovalMode mode) =>
    switch (mode) {
      PostApprovalMode.off => l10n.approvalOff,
      PostApprovalMode.membersOnly => l10n.approvalMembers,
      PostApprovalMode.everyoneExceptAdmins => l10n.approvalNonAdmins,
    };

/// One community post card. Deliberately compact: no follower counts, no big
/// like numbers, no nested metadata rows.
class PostCard extends StatelessWidget {
  const PostCard({
    required this.post,
    required this.showRoleBadge,
    required this.commentCount,
    required this.reactionCount,
    required this.myReaction,
    required this.onOpen,
    required this.onReact,
    this.trailingMenu,
    super.key,
  });

  final WorkspacePost post;
  final bool showRoleBadge;
  final int commentCount;
  final int reactionCount;
  final ReactionType? myReaction;
  final VoidCallback onOpen;
  final ValueChanged<ReactionType?> onReact;
  final Widget? trailingMenu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final image = post.imagePath;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MemberAvatar(name: post.authorName, radius: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                post.authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                            ),
                            if (showRoleBadge && !post.isAnnouncement) ...[
                              const SizedBox(width: 6),
                              StatusChip(
                                label: memberRoleLabel(l10n, post.authorRole),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          shortAgo(post.createdAt),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    postTypeIcon(post.type),
                    size: 18,
                    color: theme.colorScheme.outline,
                  ),
                  ?trailingMenu,
                ],
              ),
              if (post.isAnnouncement) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  children: [
                    StatusChip(
                      label: l10n.announcement,
                      tone: StatusTone.positive,
                    ),
                    if (post.isPinnedLive)
                      StatusChip(
                        label: l10n.pinnedLabel,
                        tone: StatusTone.warning,
                      ),
                    if (post.isImportant)
                      StatusChip(
                        label: l10n.importantLabel,
                        tone: StatusTone.negative,
                      ),
                  ],
                ),
              ],
              if (post.text.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(post.text, style: theme.textTheme.bodyMedium),
              ],
              if (image != null && File(image).existsSync()) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 16 / 10,
                    child: Image.file(File(image), fit: BoxFit.cover),
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Row(
                children: [
                  _ReactionButton(
                    active: myReaction,
                    count: reactionCount,
                    onSelect: onReact,
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.mode_comment_outlined, size: 18),
                    label: Text('$commentCount'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReactionButton extends StatelessWidget {
  const _ReactionButton({
    required this.active,
    required this.count,
    required this.onSelect,
  });

  final ReactionType? active;
  final int count;
  final ValueChanged<ReactionType?> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return TextButton.icon(
      onPressed: () => _showPicker(context),
      icon: Icon(
        active == null ? Icons.thumb_up_outlined : reactionIcon(active!),
        size: 18,
        color: active == null ? null : theme.colorScheme.primary,
      ),
      label: Text(
        count == 0
            ? (active == null ? l10n.likeLabel : reactionLabel(l10n, active!))
            : '$count',
      ),
    );
  }

  Future<void> _showPicker(BuildContext context) async {
    final selected = await showModalBottomSheet<ReactionType?>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (final type in ReactionType.values)
                _ReactionOption(
                  type: type,
                  selected: active == type,
                  onTap: () => Navigator.of(
                    sheetContext,
                  ).pop(active == type ? null : type),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != active) onSelect(selected);
  }
}

class _ReactionOption extends StatelessWidget {
  const _ReactionOption({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final ReactionType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Icon(
              reactionIcon(type),
              color: selected ? theme.colorScheme.primary : null,
            ),
            const SizedBox(height: 4),
            Text(reactionLabel(l10n, type), style: theme.textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
