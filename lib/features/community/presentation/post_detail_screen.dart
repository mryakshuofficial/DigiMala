import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show shortAgo;
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../../workspace/presentation/widgets/role_picker_sheet.dart';
import '../../workspace/providers/membership_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/community_models.dart';
import '../providers/community_controller.dart';
import 'widgets/community_widgets.dart';
import 'widgets/report_sheet.dart';

/// Post with its comment thread. Comments stay flat — no nested replies, no
/// per-comment reactions, per the phase scope.
class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen({
    required this.workspaceId,
    required this.postId,
    super.key,
  });

  final String workspaceId;
  final String postId;

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final community = ref.watch(communityControllerProvider);
    final post = community.postById(widget.postId);
    final access = ref.watch(workspaceAccessProvider(widget.workspaceId));
    if (post == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final settings = community.settingsFor(widget.workspaceId);
    final comments = community.commentsOf(post.id);
    final myReaction = community.reactionOf(post.id, access.userId);
    final canComment =
        settings.communityEnabled &&
        settings.commentsEnabled &&
        post.commentsEnabled &&
        access.isActiveMember;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.commentsLabel)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                children: [
                  PostCard(
                    post: post,
                    showRoleBadge: settings.showRoleBadges,
                    commentCount: comments.length,
                    reactionCount: community.reactionCount(post.id),
                    myReaction: myReaction,
                    onOpen: () {},
                    onReact: (type) {
                      final userId = access.userId;
                      if (userId == null) {
                        showNotAllowed(context);
                        return;
                      }
                      ref
                          .read(communityControllerProvider.notifier)
                          .react(post.id, memberId: userId, type: type);
                    },
                    trailingMenu: IconButton(
                      icon: const Icon(Icons.flag_outlined),
                      tooltip: l10n.reportLabel,
                      onPressed: access.userId == null
                          ? null
                          : () => showReportSheet(
                              context,
                              ref,
                              workspaceId: widget.workspaceId,
                              contentType: ReportContentType.post,
                              contentId: post.id,
                              reporterMemberId: access.userId!,
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.commentsLabel,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  if (comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: Text(l10n.noComments)),
                    )
                  else
                    for (final comment in comments)
                      _CommentTile(
                        workspaceId: widget.workspaceId,
                        comment: comment,
                        access: access,
                      ),
                ],
              ),
            ),
            if (canComment)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _commentController,
                          maxLength: commentTextLimit,
                          buildCounter:
                              (
                                _, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) => null,
                          decoration: InputDecoration(
                            hintText: l10n.addComment,
                            isDense: true,
                            border: const OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        icon: const Icon(Icons.send_rounded),
                        onPressed: _submitComment,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitComment() async {
    final text = _commentController.text;
    if (text.trim().isEmpty) return;
    final l10n = context.l10n;
    final access = ref.read(workspaceAccessProvider(widget.workspaceId));
    final identity = ref.read(currentMemberIdentityProvider);
    final result = ref
        .read(communityControllerProvider.notifier)
        .addComment(
          widget.postId,
          actor: access,
          authorName: identity?.displayName ?? 'DigiMala User',
          text: text,
        );
    if (!mounted) return;
    if (result.isDenied) {
      showNotAllowed(context);
      return;
    }
    _commentController.clear();
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.commentLabel)));
  }
}

class _CommentTile extends ConsumerWidget {
  const _CommentTile({
    required this.workspaceId,
    required this.comment,
    required this.access,
  });

  final String workspaceId;
  final WorkspaceComment comment;
  final WorkspaceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isOwn = comment.authorMemberId == access.userId;
    final canModerate = access.canModerateCommunity;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MemberAvatar(name: comment.authorName, radius: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  comment.authorName,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Text(
                  comment.text,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                Text(
                  shortAgo(comment.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (isOwn || canModerate)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, size: 18),
              onSelected: (value) {
                final controller = ref.read(
                  communityControllerProvider.notifier,
                );
                final result = value == 'delete'
                    ? controller.deleteOwnComment(comment.id, actor: access)
                    : controller.moderateComment(
                        comment.id,
                        actor: access,
                        status: CommentStatus.removed,
                      );
                if (result.isDenied) showNotAllowed(context);
              },
              itemBuilder: (menuContext) => [
                if (isOwn)
                  PopupMenuItem(value: 'delete', child: Text(l10n.delete))
                else
                  PopupMenuItem(value: 'moderate', child: Text(l10n.remove)),
              ],
            )
          else if (access.userId != null)
            IconButton(
              icon: const Icon(Icons.flag_outlined, size: 16),
              onPressed: () => showReportSheet(
                context,
                ref,
                workspaceId: workspaceId,
                contentType: ReportContentType.comment,
                contentId: comment.id,
                reporterMemberId: access.userId!,
              ),
            ),
        ],
      ),
    );
  }
}
