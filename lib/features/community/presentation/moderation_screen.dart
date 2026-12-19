import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show CompactEmptyState, shortAgo;
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../../workspace/presentation/widgets/role_picker_sheet.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/community_models.dart';
import '../providers/community_controller.dart';
import 'widgets/community_widgets.dart';

/// Owner/Admin/Moderator review queue: pending posts, open reports, hidden
/// content. One compact tabbed screen, no desktop-style tables.
class ModerationScreen extends ConsumerWidget {
  const ModerationScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    if (!access.canModerateCommunity) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.moderation)),
        body: Center(child: Text(l10n.notAllowed)),
      );
    }
    final community = ref.watch(communityControllerProvider);
    final pending = community.pendingOf(workspaceId);
    final reports = community.openReportsOf(workspaceId);
    final hidden = community.hiddenOf(workspaceId);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.moderation),
          bottom: TabBar(
            tabs: [
              Tab(text: '${l10n.pendingPosts} ${pending.length}'),
              Tab(text: '${l10n.reportsLabel} ${reports.length}'),
              Tab(text: '${l10n.hiddenLabel} ${hidden.length}'),
            ],
          ),
        ),
        body: SafeArea(
          child: TabBarView(
            children: [
              _PendingTab(posts: pending, access: access),
              _ReportsTab(
                workspaceId: workspaceId,
                reports: reports,
                access: access,
              ),
              _HiddenTab(posts: hidden, access: access),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingTab extends ConsumerWidget {
  const _PendingTab({required this.posts, required this.access});

  final List<WorkspacePost> posts;
  final WorkspaceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (posts.isEmpty) {
      return CompactEmptyState(
        icon: Icons.task_alt_rounded,
        label: l10n.nothingPending,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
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
                          Text(
                            post.authorName,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            shortAgo(post.createdAt),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    StatusChip(label: postTypeLabel(l10n, post.type)),
                  ],
                ),
                if (post.text.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(post.text, maxLines: 3, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        final result = ref
                            .read(communityControllerProvider.notifier)
                            .rejectPost(post.id, actor: access);
                        if (result.isDenied) showNotAllowed(context);
                      },
                      child: Text(l10n.reject),
                    ),
                    const SizedBox(width: 6),
                    FilledButton(
                      onPressed: () {
                        final result = ref
                            .read(communityControllerProvider.notifier)
                            .approvePost(post.id, actor: access);
                        if (result.isDenied) showNotAllowed(context);
                      },
                      child: Text(l10n.approve),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ReportsTab extends ConsumerWidget {
  const _ReportsTab({
    required this.workspaceId,
    required this.reports,
    required this.access,
  });

  final String workspaceId;
  final List<CommunityReport> reports;
  final WorkspaceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (reports.isEmpty) {
      return CompactEmptyState(
        icon: Icons.flag_outlined,
        label: l10n.noReports,
      );
    }
    final community = ref.watch(communityControllerProvider);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      itemCount: reports.length,
      itemBuilder: (context, index) {
        final report = reports[index];
        final post = report.contentType == ReportContentType.post
            ? community.postById(report.contentId)
            : community
                  .commentById(report.contentId)
                  ?.let((comment) => community.postById(comment.postId));
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      report.contentType == ReportContentType.post
                          ? Icons.article_outlined
                          : Icons.mode_comment_outlined,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        reportReasonLabel(l10n, report.reason),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      shortAgo(report.createdAt),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                if (report.note != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    report.note!,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => _resolve(
                        ref,
                        context,
                        report.id,
                        ReportStatus.dismissed,
                      ),
                      child: Text(l10n.dismissLabel),
                    ),
                    if (post != null)
                      TextButton(
                        onPressed: () {
                          ref
                              .read(communityControllerProvider.notifier)
                              .moderatePost(
                                post.id,
                                actor: access,
                                status: PostStatus.hidden,
                              );
                          _resolve(
                            ref,
                            context,
                            report.id,
                            ReportStatus.actionTaken,
                          );
                        },
                        child: Text(l10n.hideContent),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _resolve(
    WidgetRef ref,
    BuildContext context,
    String reportId,
    ReportStatus status,
  ) {
    final result = ref
        .read(communityControllerProvider.notifier)
        .resolveReport(reportId, actor: access, status: status);
    if (result.isDenied) showNotAllowed(context);
  }
}

class _HiddenTab extends ConsumerWidget {
  const _HiddenTab({required this.posts, required this.access});

  final List<WorkspacePost> posts;
  final WorkspaceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (posts.isEmpty) {
      return CompactEmptyState(
        icon: Icons.visibility_off_outlined,
        label: l10n.nothingHidden,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return Card(
          child: ListTile(
            leading: MemberAvatar(name: post.authorName, radius: 16),
            title: Text(
              post.text.isEmpty ? postTypeLabel(l10n, post.type) : post.text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(post.authorName),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                final result = ref
                    .read(communityControllerProvider.notifier)
                    .moderatePost(
                      post.id,
                      actor: access,
                      status: value == 'restore'
                          ? PostStatus.published
                          : PostStatus.removed,
                    );
                if (result.isDenied) showNotAllowed(context);
              },
              itemBuilder: (menuContext) => [
                PopupMenuItem(value: 'restore', child: Text(l10n.restoreLabel)),
                PopupMenuItem(value: 'remove', child: Text(l10n.remove)),
              ],
            ),
          ),
        );
      },
    );
  }
}

extension _Let<T> on T {
  R let<R>(R Function(T value) block) => block(this);
}
