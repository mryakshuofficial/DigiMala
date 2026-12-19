import '../../workspace/domain/workspace_models.dart';

enum PostType { announcement, text, photo, quote, prayer, event }

enum PostStatus { draft, pending, published, hidden, removed }

enum ReactionType { like, pray, respect }

enum CommentStatus { published, hidden, removed }

enum ReportContentType { post, comment }

enum ReportReason { spam, inappropriate, misleading, other }

enum ReportStatus { open, reviewed, dismissed, actionTaken }

/// Who has to wait for approval before their content appears.
enum PostApprovalMode { off, membersOnly, everyoneExceptAdmins }

/// Longest text a post may carry.
const int postTextLimit = 500;

/// Longest text a comment may carry.
const int commentTextLimit = 250;

/// How many pinned announcements stay at the top of the feed.
const int maxPinnedPosts = 3;

T _enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

DateTime _dateOf(Object? raw) =>
    DateTime.tryParse(raw as String? ?? '') ?? DateTime.now();

DateTime? _optionalDate(Object? raw) =>
    raw is String ? DateTime.tryParse(raw) : null;

String? _optionalText(Object? raw) {
  final value = (raw as String?)?.trim();
  return value == null || value.isEmpty ? null : value;
}

String _clampText(String value, int limit) {
  final trimmed = value.trim();
  return trimmed.length <= limit ? trimmed : trimmed.substring(0, limit);
}

/// One community post inside a workspace.
///
/// Reaction and comment counts are deliberately NOT stored on the post: they
/// are derived from the reaction and comment records so a deleted comment or a
/// changed reaction can never leave a stale number behind.
class WorkspacePost {
  const WorkspacePost({
    required this.id,
    required this.workspaceId,
    required this.authorMemberId,
    required this.authorName,
    required this.authorRole,
    required this.type,
    required this.text,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.imagePath,
    this.isPinned = false,
    this.isImportant = false,
    this.commentsEnabled = true,
    this.reviewedBy,
    this.reviewedAt,
  });

  final String id;
  final String workspaceId;
  final String authorMemberId;
  final String authorName;
  final WorkspaceRole authorRole;
  final PostType type;
  final String text;
  final String? imagePath;
  final PostStatus status;
  final bool isPinned;
  final bool isImportant;
  final bool commentsEnabled;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  bool get isPublished => status == PostStatus.published;
  bool get isPending => status == PostStatus.pending;
  bool get isHidden => status == PostStatus.hidden;
  bool get isAnnouncement => type == PostType.announcement;

  /// A pinned announcement only floats to the top while it is live.
  bool get isPinnedLive => isPinned && isPublished && isAnnouncement;

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'authorMemberId': authorMemberId,
    'authorName': authorName,
    'authorRole': authorRole.name,
    'type': type.name,
    'text': text,
    'imagePath': imagePath,
    'status': status.name,
    'isPinned': isPinned,
    'isImportant': isImportant,
    'commentsEnabled': commentsEnabled,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'reviewedBy': reviewedBy,
    'reviewedAt': reviewedAt?.toIso8601String(),
  };

  factory WorkspacePost.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final authorMemberId = json['authorMemberId'] as String? ?? '';
    final text = (json['text'] as String? ?? '').trim();
    final imagePath = _optionalText(json['imagePath']);
    // A post with neither text nor an image carries nothing worth showing.
    if (id.isEmpty ||
        workspaceId.isEmpty ||
        authorMemberId.isEmpty ||
        (text.isEmpty && imagePath == null)) {
      throw const FormatException('Invalid post');
    }
    return WorkspacePost(
      id: id,
      workspaceId: workspaceId,
      authorMemberId: authorMemberId,
      authorName: _optionalText(json['authorName']) ?? 'DigiMala User',
      authorRole: _enumOf(
        WorkspaceRole.values,
        json['authorRole'],
        WorkspaceRole.member,
      ),
      type: _enumOf(PostType.values, json['type'], PostType.text),
      text: _clampText(text, postTextLimit),
      imagePath: imagePath,
      status: _enumOf(PostStatus.values, json['status'], PostStatus.published),
      isPinned: json['isPinned'] as bool? ?? false,
      isImportant: json['isImportant'] as bool? ?? false,
      commentsEnabled: json['commentsEnabled'] as bool? ?? true,
      createdAt: _dateOf(json['createdAt']),
      updatedAt: _dateOf(json['updatedAt']),
      reviewedBy: _optionalText(json['reviewedBy']),
      reviewedAt: _optionalDate(json['reviewedAt']),
    );
  }

  WorkspacePost copyWith({
    PostType? type,
    String? text,
    String? imagePath,
    bool clearImagePath = false,
    PostStatus? status,
    bool? isPinned,
    bool? isImportant,
    bool? commentsEnabled,
    DateTime? updatedAt,
    String? reviewedBy,
    DateTime? reviewedAt,
  }) => WorkspacePost(
    id: id,
    workspaceId: workspaceId,
    authorMemberId: authorMemberId,
    authorName: authorName,
    authorRole: authorRole,
    type: type ?? this.type,
    text: text == null ? this.text : _clampText(text, postTextLimit),
    imagePath: clearImagePath ? null : imagePath ?? this.imagePath,
    status: status ?? this.status,
    isPinned: isPinned ?? this.isPinned,
    isImportant: isImportant ?? this.isImportant,
    commentsEnabled: commentsEnabled ?? this.commentsEnabled,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now(),
    reviewedBy: reviewedBy ?? this.reviewedBy,
    reviewedAt: reviewedAt ?? this.reviewedAt,
  );
}

class WorkspaceComment {
  const WorkspaceComment({
    required this.id,
    required this.postId,
    required this.workspaceId,
    required this.authorMemberId,
    required this.authorName,
    required this.text,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String postId;
  final String workspaceId;
  final String authorMemberId;
  final String authorName;
  final String text;
  final CommentStatus status;
  final DateTime createdAt;

  bool get isPublished => status == CommentStatus.published;

  Map<String, Object?> toJson() => {
    'id': id,
    'postId': postId,
    'workspaceId': workspaceId,
    'authorMemberId': authorMemberId,
    'authorName': authorName,
    'text': text,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory WorkspaceComment.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final postId = json['postId'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final text = (json['text'] as String? ?? '').trim();
    if (id.isEmpty || postId.isEmpty || workspaceId.isEmpty || text.isEmpty) {
      throw const FormatException('Invalid comment');
    }
    return WorkspaceComment(
      id: id,
      postId: postId,
      workspaceId: workspaceId,
      authorMemberId: json['authorMemberId'] as String? ?? '',
      authorName: _optionalText(json['authorName']) ?? 'DigiMala User',
      text: _clampText(text, commentTextLimit),
      status: _enumOf(
        CommentStatus.values,
        json['status'],
        CommentStatus.published,
      ),
      createdAt: _dateOf(json['createdAt']),
    );
  }

  WorkspaceComment copyWith({CommentStatus? status}) => WorkspaceComment(
    id: id,
    postId: postId,
    workspaceId: workspaceId,
    authorMemberId: authorMemberId,
    authorName: authorName,
    text: text,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}

/// One member's single reaction to one post. Changing the reaction replaces
/// this record rather than adding another.
class PostReaction {
  const PostReaction({
    required this.id,
    required this.workspaceId,
    required this.postId,
    required this.memberId,
    required this.type,
    required this.createdAt,
  });

  final String id;
  final String workspaceId;
  final String postId;
  final String memberId;
  final ReactionType type;
  final DateTime createdAt;

  /// Deterministic id so a member can never hold two reactions on one post.
  static String idFor(String postId, String memberId) =>
      'reaction_${postId}_$memberId';

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'postId': postId,
    'memberId': memberId,
    'type': type.name,
    'createdAt': createdAt.toIso8601String(),
  };

  factory PostReaction.fromJson(Map<String, Object?> json) {
    final postId = json['postId'] as String? ?? '';
    final memberId = json['memberId'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    if (postId.isEmpty || memberId.isEmpty || workspaceId.isEmpty) {
      throw const FormatException('Invalid reaction');
    }
    return PostReaction(
      id: json['id'] as String? ?? PostReaction.idFor(postId, memberId),
      workspaceId: workspaceId,
      postId: postId,
      memberId: memberId,
      type: _enumOf(ReactionType.values, json['type'], ReactionType.like),
      createdAt: _dateOf(json['createdAt']),
    );
  }
}

class CommunityReport {
  const CommunityReport({
    required this.id,
    required this.workspaceId,
    required this.contentType,
    required this.contentId,
    required this.reporterMemberId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.note,
    this.reviewedBy,
    this.reviewedAt,
  });

  final String id;
  final String workspaceId;
  final ReportContentType contentType;
  final String contentId;
  final String reporterMemberId;
  final ReportReason reason;
  final String? note;
  final ReportStatus status;
  final DateTime createdAt;
  final String? reviewedBy;
  final DateTime? reviewedAt;

  bool get isOpen => status == ReportStatus.open;

  /// Deterministic id: the same member reporting the same content again does
  /// not create a second entry.
  static String idFor(
    ReportContentType type,
    String contentId,
    String reporterId,
  ) => 'report_${type.name}_${contentId}_$reporterId';

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'contentType': contentType.name,
    'contentId': contentId,
    'reporterMemberId': reporterMemberId,
    'reason': reason.name,
    'note': note,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'reviewedBy': reviewedBy,
    'reviewedAt': reviewedAt?.toIso8601String(),
  };

  factory CommunityReport.fromJson(Map<String, Object?> json) {
    final workspaceId = json['workspaceId'] as String? ?? '';
    final contentId = json['contentId'] as String? ?? '';
    final reporter = json['reporterMemberId'] as String? ?? '';
    if (workspaceId.isEmpty || contentId.isEmpty || reporter.isEmpty) {
      throw const FormatException('Invalid report');
    }
    final contentType = _enumOf(
      ReportContentType.values,
      json['contentType'],
      ReportContentType.post,
    );
    return CommunityReport(
      id:
          json['id'] as String? ??
          CommunityReport.idFor(contentType, contentId, reporter),
      workspaceId: workspaceId,
      contentType: contentType,
      contentId: contentId,
      reporterMemberId: reporter,
      reason: _enumOf(ReportReason.values, json['reason'], ReportReason.other),
      note: _optionalText(json['note']),
      status: _enumOf(ReportStatus.values, json['status'], ReportStatus.open),
      createdAt: _dateOf(json['createdAt']),
      reviewedBy: _optionalText(json['reviewedBy']),
      reviewedAt: _optionalDate(json['reviewedAt']),
    );
  }

  CommunityReport copyWith({
    ReportStatus? status,
    String? reviewedBy,
    DateTime? reviewedAt,
  }) => CommunityReport(
    id: id,
    workspaceId: workspaceId,
    contentType: contentType,
    contentId: contentId,
    reporterMemberId: reporterMemberId,
    reason: reason,
    note: note,
    status: status ?? this.status,
    createdAt: createdAt,
    reviewedBy: reviewedBy ?? this.reviewedBy,
    reviewedAt: reviewedAt ?? this.reviewedAt,
  );
}

/// Per-workspace community configuration.
class CommunitySettings {
  const CommunitySettings({
    required this.workspaceId,
    this.communityEnabled = true,
    this.membersCanPost = true,
    this.postApproval = PostApprovalMode.off,
    this.commentsEnabled = true,
    this.prayerRequestsEnabled = true,
    this.showRoleBadges = true,
  });

  final String workspaceId;
  final bool communityEnabled;
  final bool membersCanPost;
  final PostApprovalMode postApproval;
  final bool commentsEnabled;
  final bool prayerRequestsEnabled;
  final bool showRoleBadges;

  Map<String, Object?> toJson() => {
    'workspaceId': workspaceId,
    'communityEnabled': communityEnabled,
    'membersCanPost': membersCanPost,
    'postApproval': postApproval.name,
    'commentsEnabled': commentsEnabled,
    'prayerRequestsEnabled': prayerRequestsEnabled,
    'showRoleBadges': showRoleBadges,
  };

  factory CommunitySettings.fromJson(Map<String, Object?> json) {
    final workspaceId = json['workspaceId'] as String? ?? '';
    if (workspaceId.isEmpty) {
      throw const FormatException('Invalid community settings');
    }
    return CommunitySettings(
      workspaceId: workspaceId,
      communityEnabled: json['communityEnabled'] as bool? ?? true,
      membersCanPost: json['membersCanPost'] as bool? ?? true,
      postApproval: _enumOf(
        PostApprovalMode.values,
        json['postApproval'],
        PostApprovalMode.off,
      ),
      commentsEnabled: json['commentsEnabled'] as bool? ?? true,
      prayerRequestsEnabled: json['prayerRequestsEnabled'] as bool? ?? true,
      showRoleBadges: json['showRoleBadges'] as bool? ?? true,
    );
  }

  CommunitySettings copyWith({
    bool? communityEnabled,
    bool? membersCanPost,
    PostApprovalMode? postApproval,
    bool? commentsEnabled,
    bool? prayerRequestsEnabled,
    bool? showRoleBadges,
  }) => CommunitySettings(
    workspaceId: workspaceId,
    communityEnabled: communityEnabled ?? this.communityEnabled,
    membersCanPost: membersCanPost ?? this.membersCanPost,
    postApproval: postApproval ?? this.postApproval,
    commentsEnabled: commentsEnabled ?? this.commentsEnabled,
    prayerRequestsEnabled: prayerRequestsEnabled ?? this.prayerRequestsEnabled,
    showRoleBadges: showRoleBadges ?? this.showRoleBadges,
  );
}

/// Feed filter chips.
enum FeedFilter { all, announcements, posts, prayer, events }
