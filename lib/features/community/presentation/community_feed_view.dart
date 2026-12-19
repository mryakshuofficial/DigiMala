import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show CompactEmptyState;
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../../workspace/providers/membership_controller.dart'
    show currentMemberIdentityProvider;
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/community_models.dart';
import '../providers/community_controller.dart';
import 'create_post_sheet.dart';
import 'widgets/community_widgets.dart';

/// The workspace community feed: compact header, filter chips, optional
/// search, and the post list. Everything here belongs to one workspace.
class CommunityFeedView extends ConsumerStatefulWidget {
  const CommunityFeedView({required this.workspace, super.key});

  final SpiritualWorkspace workspace;

  @override
  ConsumerState<CommunityFeedView> createState() => _CommunityFeedViewState();
}

class _CommunityFeedViewState extends ConsumerState<CommunityFeedView> {
  var _filter = FeedFilter.all;
  var _searching = false;
  final _searchController = TextEditingController();
  var _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workspaceId = widget.workspace.id;
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    final community = ref.watch(communityControllerProvider);
    final settings = community.settingsFor(workspaceId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          workspace: widget.workspace,
          searching: _searching,
          searchController: _searchController,
          onToggleSearch: () => setState(() {
            _searching = !_searching;
            if (!_searching) {
              _searchController.clear();
              _query = '';
            }
          }),
          onQueryChanged: (value) => setState(() => _query = value),
          canModerate: access.canModerateCommunity,
          moderationBadge: community.moderationCount(workspaceId),
          canPost: settings.communityEnabled && access.canCreatePosts,
          onCreatePost: () => showCreatePostSheet(
            context,
            ref,
            workspaceId: workspaceId,
            authorName: _authorName(ref),
          ),
        ),
        if (!settings.communityEnabled)
          Expanded(
            child: CompactEmptyState(
              icon: Icons.groups_outlined,
              label: l10n.communityDisabled,
            ),
          )
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in FeedFilter.values) ...[
                    ChoiceChip(
                      label: Text(_filterLabel(l10n, filter)),
                      selected: _filter == filter,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: _FeedList(
              workspace: widget.workspace,
              filter: _filter,
              query: _query,
              access: access,
              showRoleBadges: settings.showRoleBadges,
              canPost: settings.communityEnabled && access.canCreatePosts,
            ),
          ),
        ],
      ],
    );
  }

  String _authorName(WidgetRef ref) {
    final identity = ref.read(currentMemberIdentityProvider);
    return identity?.displayName ?? 'DigiMala User';
  }

  String _filterLabel(AppLocalizations l10n, FeedFilter filter) =>
      switch (filter) {
        FeedFilter.all => l10n.all,
        FeedFilter.announcements => l10n.announcement,
        FeedFilter.posts => l10n.postsLabel,
        FeedFilter.prayer => l10n.prayerRequest,
        FeedFilter.events => l10n.eventUpdate,
      };
}

class _Header extends StatelessWidget {
  const _Header({
    required this.workspace,
    required this.searching,
    required this.searchController,
    required this.onToggleSearch,
    required this.onQueryChanged,
    required this.canModerate,
    required this.moderationBadge,
    required this.canPost,
    required this.onCreatePost,
  });

  final SpiritualWorkspace workspace;
  final bool searching;
  final TextEditingController searchController;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onQueryChanged;
  final bool canModerate;
  final int moderationBadge;
  final bool canPost;
  final VoidCallback onCreatePost;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                MemberAvatar(
                  name: workspace.name,
                  imagePath: workspace.logoPath,
                  radius: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workspace.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(l10n.community, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l10n.searchLabel,
                  onPressed: onToggleSearch,
                  icon: Icon(
                    searching ? Icons.close_rounded : Icons.search_rounded,
                  ),
                ),
                if (canModerate)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconButton(
                        tooltip: l10n.moderation,
                        onPressed: () => context.push(
                          '/workspaces/${workspace.id}/moderation',
                        ),
                        icon: const Icon(Icons.shield_outlined),
                      ),
                      if (moderationBadge > 0)
                        Positioned(
                          right: 4,
                          top: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.error,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 8,
                              minHeight: 8,
                            ),
                          ),
                        ),
                    ],
                  ),
                if (canPost)
                  IconButton.filledTonal(
                    tooltip: l10n.createPost,
                    onPressed: onCreatePost,
                    icon: const Icon(Icons.add_rounded),
                  ),
              ],
            ),
            if (searching)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: TextField(
                  controller: searchController,
                  autofocus: true,
                  onChanged: onQueryChanged,
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l10n.searchLabel,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeedList extends ConsumerWidget {
  const _FeedList({
    required this.workspace,
    required this.filter,
    required this.query,
    required this.access,
    required this.showRoleBadges,
    required this.canPost,
  });

  final SpiritualWorkspace workspace;
  final FeedFilter filter;
  final String query;
  final WorkspaceAccess access;
  final bool showRoleBadges;
  final bool canPost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final community = ref.watch(communityControllerProvider);
    final posts = community.feed(workspace.id, filter: filter, query: query);
    if (posts.isEmpty) {
      return CompactEmptyState(
        icon: Icons.spa_outlined,
        label: l10n.communityQuiet,
        action: canPost
            ? FilledButton.icon(
                onPressed: () {
                  final identity = ref.read(currentMemberIdentityProvider);
                  showCreatePostSheet(
                    context,
                    ref,
                    workspaceId: workspace.id,
                    authorName: identity?.displayName ?? 'DigiMala User',
                  );
                },
                icon: const Icon(Icons.add_rounded),
                label: Text(l10n.createPost),
              )
            : null,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return PostCard(
          post: post,
          showRoleBadge: showRoleBadges,
          commentCount: community.commentCount(post.id),
          reactionCount: community.reactionCount(post.id),
          myReaction: community.reactionOf(post.id, access.userId),
          onOpen: () =>
              context.push('/workspaces/${workspace.id}/community/${post.id}'),
          onReact: (type) {
            final userId = access.userId;
            if (userId == null) return;
            ref
                .read(communityControllerProvider.notifier)
                .react(post.id, memberId: userId, type: type);
          },
          trailingMenu: _postMenu(context, ref, post),
        );
      },
    );
  }

  Widget? _postMenu(BuildContext context, WidgetRef ref, WorkspacePost post) {
    final l10n = context.l10n;
    final isOwn = post.authorMemberId == access.userId;
    final canPin = post.isAnnouncement && access.canCreateAnnouncements;
    final canModerate = access.canModerateCommunity;
    if (!isOwn && !canPin && !canModerate) return null;
    return PopupMenuButton<String>(
      onSelected: (value) => _handlePostAction(context, ref, post, value),
      itemBuilder: (menuContext) => [
        if (isOwn) PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
        if (canPin)
          PopupMenuItem(
            value: post.isPinned ? 'unpin' : 'pin',
            child: Text(post.isPinned ? l10n.unpinLabel : l10n.pinLabel),
          ),
        if (canModerate && !isOwn)
          PopupMenuItem(value: 'hide', child: Text(l10n.hideContent)),
      ],
    );
  }

  Future<void> _handlePostAction(
    BuildContext context,
    WidgetRef ref,
    WorkspacePost post,
    String action,
  ) async {
    final controller = ref.read(communityControllerProvider.notifier);
    switch (action) {
      case 'delete':
        final confirmed = await _confirmDelete(context);
        if (confirmed) {
          final result = controller.deleteOwnPost(post.id, actor: access);
          if (result.isDenied && context.mounted) _showDenied(context);
        }
      case 'pin':
        final result = controller.setPinned(
          post.id,
          actor: access,
          pinned: true,
        );
        if (result.isDenied && context.mounted) _showDenied(context);
      case 'unpin':
        final result = controller.setPinned(
          post.id,
          actor: access,
          pinned: false,
        );
        if (result.isDenied && context.mounted) _showDenied(context);
      case 'hide':
        final result = controller.moderatePost(
          post.id,
          actor: access,
          status: PostStatus.hidden,
        );
        if (result.isDenied && context.mounted) _showDenied(context);
    }
  }

  Future<bool> _confirmDelete(BuildContext context) async {
    final l10n = context.l10n;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deletePostQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showDenied(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.notAllowed)));
  }
}
