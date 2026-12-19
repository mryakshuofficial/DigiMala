import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../notifications/domain/notification_models.dart';
import '../../notifications/providers/notification_controller.dart';
import '../../workspace/domain/campaign_models.dart';
import '../../workspace/domain/permission_models.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/providers/workspace_dashboard_controller.dart';
import '../data/community_moderation_repository.dart';
import '../data/community_repository.dart';
import '../data/community_settings_repository.dart';
import '../domain/community_models.dart';

final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => CommunityRepository(ref.watch(sharedPreferencesProvider)),
);

final communityModerationRepositoryProvider =
    Provider<CommunityModerationRepository>(
      (ref) =>
          CommunityModerationRepository(ref.watch(sharedPreferencesProvider)),
    );

final communitySettingsRepositoryProvider =
    Provider<CommunitySettingsRepository>(
      (ref) =>
          CommunitySettingsRepository(ref.watch(sharedPreferencesProvider)),
    );

final communityControllerProvider =
    NotifierProvider<CommunityController, CommunityState>(
      CommunityController.new,
    );

/// Outcome of trying to publish a post: whether it was allowed, and whether it
/// landed as published or as pending approval.
class PostSubmission {
  const PostSubmission(this.permission, [this.post]);

  final PermissionResult permission;
  final WorkspacePost? post;

  bool get isAllowed => permission.isAllowed;
  bool get isPending => post?.isPending ?? false;
}

class CommunityController extends Notifier<CommunityState> {
  final _random = Random();
  var _busy = false;

  @override
  CommunityState build() {
    ref.listen(workspaceControllerProvider, (previous, next) {
      _dropOrphans({for (final item in next.workspaces) item.id});
    });
    final known = {
      for (final item in ref.read(workspaceControllerProvider).workspaces)
        item.id,
    };
    final repository = ref.read(communityRepositoryProvider);
    return _reconcile(
      CommunityState(
        posts: repository.loadPosts(),
        comments: repository.loadComments(),
        reactions: repository.loadReactions(),
        reports: ref.read(communityModerationRepositoryProvider).loadAll(),
        settings: ref.read(communitySettingsRepositoryProvider).loadAll(),
      ),
      known,
    );
  }

  // --------------------------------------------------------------- posting

  /// Whether [actor] may publish a post of [type] right now. Combines the role
  /// permission with the workspace community settings so no screen has to.
  PermissionResult canPost(
    String workspaceId,
    WorkspaceAccess actor,
    PostType type,
  ) {
    final settings = state.settingsFor(workspaceId);
    if (!settings.communityEnabled) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.canCreatePosts) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    if (type == PostType.announcement && !actor.canCreateAnnouncements) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    if (type == PostType.prayer && !settings.prayerRequestsEnabled) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (actor.role == WorkspaceRole.member && !settings.membersCanPost) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    return const PermissionResult.allowed();
  }

  /// Whether content by [actor] has to be reviewed before it appears.
  bool requiresApproval(String workspaceId, WorkspaceAccess actor) {
    final settings = state.settingsFor(workspaceId);
    return switch (settings.postApproval) {
      PostApprovalMode.off => false,
      PostApprovalMode.membersOnly => actor.role == WorkspaceRole.member,
      PostApprovalMode.everyoneExceptAdmins =>
        !(actor.isOwner || actor.role == WorkspaceRole.admin),
    };
  }

  PostSubmission createPost({
    required String workspaceId,
    required WorkspaceAccess actor,
    required String authorName,
    required PostType type,
    required String text,
    String? imagePath,
    bool commentsEnabled = true,
    bool pinned = false,
    bool important = false,
  }) {
    final decision = canPost(workspaceId, actor, type);
    if (decision.isDenied) return PostSubmission(decision);
    final body = text.trim();
    if (body.isEmpty && imagePath == null) {
      return const PostSubmission(
        PermissionResult.denied(PermissionDenial.disabled),
      );
    }
    if (_busy || actor.userId == null) {
      return const PostSubmission(
        PermissionResult.denied(PermissionDenial.notAMember),
      );
    }
    _busy = true;
    try {
      final now = DateTime.now();
      final pending = requiresApproval(workspaceId, actor);
      // Only somebody who may create announcements can pin or flag one.
      final mayHighlight =
          type == PostType.announcement && actor.canCreateAnnouncements;
      final post = WorkspacePost(
        id: _newId('post'),
        workspaceId: workspaceId,
        authorMemberId: actor.userId!,
        authorName: authorName,
        authorRole: actor.role ?? WorkspaceRole.member,
        type: type,
        text: body,
        imagePath: imagePath,
        status: pending ? PostStatus.pending : PostStatus.published,
        isPinned: mayHighlight && pinned && !pending,
        isImportant: mayHighlight && important,
        commentsEnabled: commentsEnabled,
        createdAt: now,
        updatedAt: now,
      );
      _apply(posts: _enforcePinLimit([...state.posts, post], workspaceId));
      _enqueuePost(post);
      if (post.isPublished && post.isAnnouncement) {
        _logActivity(
          workspaceId,
          WorkspaceActivityType.announcementCreated,
          post.text,
        );
        ref
            .read(notificationControllerProvider.notifier)
            .notify(
              category: NotificationCategory.announcements,
              title: post.authorName,
              body: post.text,
              workspaceId: workspaceId,
              route: '/workspaces/$workspaceId/community/${post.id}',
            );
      }
      return PostSubmission(decision, post);
    } finally {
      _busy = false;
    }
  }

  /// Authors edit their own content; moderators never rewrite someone's words,
  /// they only hide or remove.
  PermissionResult editPost(
    String postId, {
    required WorkspaceAccess actor,
    String? text,
    String? imagePath,
    bool clearImage = false,
    bool? commentsEnabled,
  }) {
    final post = state.postById(postId);
    if (post == null) {
      return const PermissionResult.denied(PermissionDenial.notAMember);
    }
    if (post.authorMemberId != actor.userId) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    if (post.status == PostStatus.removed) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    final updated = post.copyWith(
      text: text,
      imagePath: imagePath,
      clearImagePath: clearImage,
      commentsEnabled: commentsEnabled,
    );
    _replacePost(updated);
    _enqueuePost(updated, isModeration: true);
    return const PermissionResult.allowed();
  }

  /// The author may delete their own post; a moderator uses [removeContent].
  PermissionResult deleteOwnPost(
    String postId, {
    required WorkspaceAccess actor,
  }) {
    final post = state.postById(postId);
    if (post == null) {
      return const PermissionResult.denied(PermissionDenial.notAMember);
    }
    if (post.authorMemberId != actor.userId) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = post.copyWith(status: PostStatus.removed, isPinned: false);
    _replacePost(updated);
    _enqueuePost(updated, isModeration: true);
    return const PermissionResult.allowed();
  }

  PermissionResult setPinned(
    String postId, {
    required WorkspaceAccess actor,
    required bool pinned,
  }) {
    final post = state.postById(postId);
    if (post == null || !post.isAnnouncement) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.canCreateAnnouncements) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final posts = [
      for (final item in state.posts)
        if (item.id == postId) item.copyWith(isPinned: pinned) else item,
    ];
    _apply(posts: _enforcePinLimit(posts, post.workspaceId));
    _enqueuePost(state.postById(postId));
    return const PermissionResult.allowed();
  }

  // ------------------------------------------------------------ moderation

  PermissionResult approvePost(
    String postId, {
    required WorkspaceAccess actor,
  }) {
    final post = state.postById(postId);
    if (post == null || !post.isPending) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.moderatePosts)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = post.copyWith(
      status: PostStatus.published,
      reviewedBy: actor.userId,
      reviewedAt: DateTime.now(),
    );
    _replacePost(updated);
    _enqueuePost(updated, isModeration: true);
    _logActivity(
      post.workspaceId,
      WorkspaceActivityType.postApproved,
      post.authorName,
    );
    return const PermissionResult.allowed();
  }

  PermissionResult rejectPost(String postId, {required WorkspaceAccess actor}) {
    final post = state.postById(postId);
    if (post == null || !post.isPending) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.moderatePosts)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = post.copyWith(
      status: PostStatus.hidden,
      reviewedBy: actor.userId,
      reviewedAt: DateTime.now(),
    );
    _replacePost(updated);
    _enqueuePost(updated, isModeration: true);
    _logActivity(
      post.workspaceId,
      WorkspaceActivityType.postRejected,
      post.authorName,
    );
    return const PermissionResult.allowed();
  }

  PermissionResult moderatePost(
    String postId, {
    required WorkspaceAccess actor,
    required PostStatus status,
  }) {
    final post = state.postById(postId);
    if (post == null) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.moderatePosts)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = post.copyWith(
      status: status,
      isPinned: status == PostStatus.published && post.isPinned,
      reviewedBy: actor.userId,
      reviewedAt: DateTime.now(),
    );
    _replacePost(updated);
    _enqueuePost(updated, isModeration: true);
    return const PermissionResult.allowed();
  }

  PermissionResult moderateComment(
    String commentId, {
    required WorkspaceAccess actor,
    required CommentStatus status,
  }) {
    final comment = state.commentById(commentId);
    if (comment == null) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.moderateComments)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    _replaceComment(comment.copyWith(status: status));
    return const PermissionResult.allowed();
  }

  // -------------------------------------------------------------- comments

  PermissionResult addComment(
    String postId, {
    required WorkspaceAccess actor,
    required String authorName,
    required String text,
  }) {
    final post = state.postById(postId);
    final body = text.trim();
    if (post == null || !post.isPublished || body.isEmpty) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    final settings = state.settingsFor(post.workspaceId);
    if (!settings.communityEnabled ||
        !settings.commentsEnabled ||
        !post.commentsEnabled) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.isActiveMember || actor.userId == null) {
      return const PermissionResult.denied(PermissionDenial.notAMember);
    }
    final comment = WorkspaceComment(
      id: _newId('comment'),
      postId: postId,
      workspaceId: post.workspaceId,
      authorMemberId: actor.userId!,
      authorName: authorName,
      text: body,
      status: CommentStatus.published,
      createdAt: DateTime.now(),
    );
    _apply(comments: [...state.comments, comment]);
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.commentCreation,
            entityId: comment.id,
            payload: comment.toJson(),
          ),
    );
    _logActivity(
      post.workspaceId,
      WorkspaceActivityType.commentAdded,
      authorName,
    );
    return const PermissionResult.allowed();
  }

  PermissionResult deleteOwnComment(
    String commentId, {
    required WorkspaceAccess actor,
  }) {
    final comment = state.commentById(commentId);
    if (comment == null) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (comment.authorMemberId != actor.userId) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    _replaceComment(comment.copyWith(status: CommentStatus.removed));
    return const PermissionResult.allowed();
  }

  // ------------------------------------------------------------- reactions

  /// Sets, replaces or clears the member's single reaction on a post.
  void react(String postId, {required String memberId, ReactionType? type}) {
    final post = state.postById(postId);
    if (post == null || !post.isPublished) return;
    final id = PostReaction.idFor(postId, memberId);
    final reactions = [
      for (final item in state.reactions)
        if (item.id != id) item,
    ];
    if (type != null) {
      reactions.add(
        PostReaction(
          id: id,
          workspaceId: post.workspaceId,
          postId: postId,
          memberId: memberId,
          type: type,
          createdAt: DateTime.now(),
        ),
      );
    }
    _apply(reactions: reactions);
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.reactionUpdate,
            entityId: id,
            payload: {
              'postId': postId,
              'type': type?.name,
              'active': type != null,
            },
          ),
    );
  }

  // --------------------------------------------------------------- reports

  /// Files a report. The same member reporting the same content twice simply
  /// refreshes their existing report instead of creating a duplicate.
  bool reportContent({
    required String workspaceId,
    required ReportContentType contentType,
    required String contentId,
    required String reporterMemberId,
    required ReportReason reason,
    String? note,
  }) {
    final id = CommunityReport.idFor(contentType, contentId, reporterMemberId);
    if (state.reports.any((item) => item.id == id)) return false;
    final report = CommunityReport(
      id: id,
      workspaceId: workspaceId,
      contentType: contentType,
      contentId: contentId,
      reporterMemberId: reporterMemberId,
      reason: reason,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
      status: ReportStatus.open,
      createdAt: DateTime.now(),
    );
    _apply(reports: [report, ...state.reports]);
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.reportCreation,
            entityId: report.id,
            payload: report.toJson(),
          ),
    );
    _logActivity(
      workspaceId,
      WorkspaceActivityType.reportReceived,
      reason.name,
    );
    return true;
  }

  PermissionResult resolveReport(
    String reportId, {
    required WorkspaceAccess actor,
    required ReportStatus status,
  }) {
    final report = state.reportById(reportId);
    if (report == null || !report.isOpen) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.canModerateCommunity) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    _apply(
      reports: [
        for (final item in state.reports)
          if (item.id == reportId)
            item.copyWith(
              status: status,
              reviewedBy: actor.userId,
              reviewedAt: DateTime.now(),
            )
          else
            item,
      ],
    );
    return const PermissionResult.allowed();
  }

  void mergeFromRemote({
    required List<WorkspacePost> posts,
    required List<WorkspaceComment> comments,
    required List<PostReaction> reactions,
    required List<CommunityReport> reports,
  }) {
    final postMap = <String, WorkspacePost>{
      for (final p in state.posts) deterministicUuid(p.id): p,
    };
    for (final p in posts) {
      postMap[deterministicUuid(p.id)] = p;
    }
    final commentMap = <String, WorkspaceComment>{
      for (final c in state.comments) deterministicUuid(c.id): c,
    };
    for (final c in comments) {
      commentMap[deterministicUuid(c.id)] = c;
    }
    final reactionMap = <String, PostReaction>{
      for (final r in state.reactions) r.id: r,
    };
    for (final r in reactions) {
      reactionMap[r.id] = r;
    }
    final reportMap = <String, CommunityReport>{
      for (final rep in state.reports) deterministicUuid(rep.id): rep,
    };
    for (final rep in reports) {
      reportMap[deterministicUuid(rep.id)] = rep;
    }
    _apply(
      posts: postMap.values.toList(),
      comments: commentMap.values.toList(),
      reactions: reactionMap.values.toList(),
      reports: reportMap.values.toList(),
    );
  }

  void _enqueuePost(WorkspacePost? post, {bool isModeration = false}) {
    if (post == null) return;
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: isModeration
                ? SyncOperationType.postModeration
                : SyncOperationType.postCreation,
            entityId: post.id,
            payload: post.toJson(),
          ),
    );
  }

  // -------------------------------------------------------------- settings

  PermissionResult updateSettings(
    String workspaceId, {
    required WorkspaceAccess actor,
    bool? communityEnabled,
    bool? membersCanPost,
    PostApprovalMode? postApproval,
    bool? commentsEnabled,
    bool? prayerRequestsEnabled,
    bool? showRoleBadges,
  }) {
    // Community configuration is workspace configuration: owner-level, or an
    // admin that has been granted settings management.
    if (!actor.canManageSettings && !actor.isOwner) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final current = state.settingsFor(workspaceId);
    final settings = {
      ...state.settings,
      workspaceId: current.copyWith(
        communityEnabled: communityEnabled,
        membersCanPost: membersCanPost,
        postApproval: postApproval,
        commentsEnabled: commentsEnabled,
        prayerRequestsEnabled: prayerRequestsEnabled,
        showRoleBadges: showRoleBadges,
      ),
    };
    state = state.copyWith(settings: settings);
    ref.read(communitySettingsRepositoryProvider).saveAll(settings);
    return const PermissionResult.allowed();
  }

  // ------------------------------------------------------------- internals

  /// Keeps at most [maxPinnedPosts] pinned announcements, newest first. Older
  /// ones simply stop being pinned; they stay in the feed.
  List<WorkspacePost> _enforcePinLimit(
    List<WorkspacePost> posts,
    String workspaceId,
  ) {
    final pinned = [
      for (final item in posts)
        if (item.workspaceId == workspaceId && item.isPinnedLive) item,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (pinned.length <= maxPinnedPosts) return posts;
    final demote = {for (final item in pinned.skip(maxPinnedPosts)) item.id};
    return [
      for (final item in posts)
        if (demote.contains(item.id)) item.copyWith(isPinned: false) else item,
    ];
  }

  void _replacePost(WorkspacePost post) {
    _apply(
      posts: [
        for (final item in state.posts)
          if (item.id == post.id) post else item,
      ],
    );
  }

  void _replaceComment(WorkspaceComment comment) {
    _apply(
      comments: [
        for (final item in state.comments)
          if (item.id == comment.id) comment else item,
      ],
    );
  }

  void _dropOrphans(Set<String> known) {
    final next = _reconcile(state, known);
    if (!identical(next, state)) {
      state = next;
      _persist();
    }
  }

  /// Drops content belonging to deleted workspaces, and comments or reactions
  /// whose post no longer exists.
  CommunityState _reconcile(CommunityState current, Set<String> known) {
    final posts = [
      for (final item in current.posts)
        if (known.contains(item.workspaceId)) item,
    ];
    final postIds = {for (final item in posts) item.id};
    final comments = [
      for (final item in current.comments)
        if (postIds.contains(item.postId)) item,
    ];
    final reactions = [
      for (final item in current.reactions)
        if (postIds.contains(item.postId)) item,
    ];
    final reports = [
      for (final item in current.reports)
        if (known.contains(item.workspaceId)) item,
    ];
    if (posts.length == current.posts.length &&
        comments.length == current.comments.length &&
        reactions.length == current.reactions.length &&
        reports.length == current.reports.length) {
      return current;
    }
    return current.copyWith(
      posts: posts,
      comments: comments,
      reactions: reactions,
      reports: reports,
    );
  }

  void _apply({
    List<WorkspacePost>? posts,
    List<WorkspaceComment>? comments,
    List<PostReaction>? reactions,
    List<CommunityReport>? reports,
  }) {
    state = state.copyWith(
      posts: posts,
      comments: comments,
      reactions: reactions,
      reports: reports,
    );
    _persist();
  }

  void _persist() {
    final repository = ref.read(communityRepositoryProvider);
    repository.savePosts(state.posts);
    repository.saveComments(state.comments);
    repository.saveReactions(state.reactions);
    ref.read(communityModerationRepositoryProvider).saveAll(state.reports);
  }

  /// Local activity entries stand in for the notifications that a backend will
  /// send later. Nothing is pushed anywhere yet.
  void _logActivity(
    String workspaceId,
    WorkspaceActivityType type,
    String title,
  ) {
    ref
        .read(workspaceDashboardControllerProvider.notifier)
        .logActivity(
          workspaceId: workspaceId,
          type: type,
          title: title.length > 60 ? title.substring(0, 60) : title,
        );
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(100000)}';
}

class CommunityState {
  const CommunityState({
    required this.posts,
    required this.comments,
    required this.reactions,
    required this.reports,
    required this.settings,
  });

  final List<WorkspacePost> posts;
  final List<WorkspaceComment> comments;
  final List<PostReaction> reactions;
  final List<CommunityReport> reports;
  final Map<String, CommunitySettings> settings;

  CommunitySettings settingsFor(String workspaceId) =>
      settings[workspaceId] ?? CommunitySettings(workspaceId: workspaceId);

  WorkspacePost? postById(String id) {
    for (final item in posts) {
      if (item.id == id) return item;
    }
    return null;
  }

  WorkspaceComment? commentById(String id) {
    for (final item in comments) {
      if (item.id == id) return item;
    }
    return null;
  }

  CommunityReport? reportById(String id) {
    for (final item in reports) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// Feed order: pinned announcements first, then everything else by date.
  /// A pinned post never appears twice.
  List<WorkspacePost> feed(
    String workspaceId, {
    FeedFilter filter = FeedFilter.all,
    String query = '',
  }) {
    final needle = query.trim().toLowerCase();
    bool matches(WorkspacePost post) {
      if (post.workspaceId != workspaceId || !post.isPublished) return false;
      if (!_matchesFilter(post, filter)) return false;
      if (needle.isEmpty) return true;
      return post.text.toLowerCase().contains(needle) ||
          post.authorName.toLowerCase().contains(needle);
    }

    final pinned = <WorkspacePost>[];
    final rest = <WorkspacePost>[];
    for (final post in posts) {
      if (!matches(post)) continue;
      (post.isPinnedLive ? pinned : rest).add(post);
    }
    pinned.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    rest.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [...pinned.take(maxPinnedPosts), ...rest];
  }

  static bool _matchesFilter(WorkspacePost post, FeedFilter filter) =>
      switch (filter) {
        FeedFilter.all => true,
        FeedFilter.announcements => post.type == PostType.announcement,
        FeedFilter.posts =>
          post.type == PostType.text ||
              post.type == PostType.photo ||
              post.type == PostType.quote,
        FeedFilter.prayer => post.type == PostType.prayer,
        FeedFilter.events => post.type == PostType.event,
      };

  List<WorkspacePost> pendingOf(String workspaceId) => [
    for (final item in posts)
      if (item.workspaceId == workspaceId && item.isPending) item,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<WorkspacePost> hiddenOf(String workspaceId) => [
    for (final item in posts)
      if (item.workspaceId == workspaceId && item.isHidden) item,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<CommunityReport> openReportsOf(String workspaceId) => [
    for (final item in reports)
      if (item.workspaceId == workspaceId && item.isOpen) item,
  ];

  List<WorkspaceComment> commentsOf(String postId) => [
    for (final item in comments)
      if (item.postId == postId && item.isPublished) item,
  ]..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  int commentCount(String postId) => commentsOf(postId).length;

  int reactionCount(String postId) =>
      reactions.where((item) => item.postId == postId).length;

  ReactionType? reactionOf(String postId, String? memberId) {
    if (memberId == null) return null;
    for (final item in reactions) {
      if (item.postId == postId && item.memberId == memberId) return item.type;
    }
    return null;
  }

  /// How many moderation items are waiting, for the badge on the entry point.
  int moderationCount(String workspaceId) =>
      pendingOf(workspaceId).length + openReportsOf(workspaceId).length;

  CommunityState copyWith({
    List<WorkspacePost>? posts,
    List<WorkspaceComment>? comments,
    List<PostReaction>? reactions,
    List<CommunityReport>? reports,
    Map<String, CommunitySettings>? settings,
  }) => CommunityState(
    posts: posts ?? this.posts,
    comments: comments ?? this.comments,
    reactions: reactions ?? this.reactions,
    reports: reports ?? this.reports,
    settings: settings ?? this.settings,
  );
}
