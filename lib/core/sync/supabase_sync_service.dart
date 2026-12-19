import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/providers/auth_controller.dart';
import '../../features/community/domain/community_models.dart';
import '../../features/community/providers/community_controller.dart';
import '../../features/events/domain/event_models.dart';
import '../../features/events/providers/event_controller.dart';
import '../../features/history/domain/jap_history_models.dart';
import '../../features/history/providers/jap_history_controller.dart';
import '../../features/library/domain/library_models.dart';
import '../../features/library/providers/library_controller.dart';
import '../../features/mala/domain/jap_models.dart';
import '../../features/notifications/domain/notification_models.dart';
import '../../features/notifications/providers/notification_controller.dart';
import '../../features/workspace/domain/campaign_models.dart';
import '../../features/workspace/domain/membership_models.dart';
import '../../features/workspace/domain/workspace_models.dart';
import '../../features/workspace/providers/campaign_controller.dart';
import '../../features/workspace/providers/membership_controller.dart';
import '../../features/workspace/providers/workspace_controller.dart';
import '../backend/api_error.dart';
import '../backend/backend_repository_providers.dart';
import '../backend/supabase_client.dart';
import '../backend/uuid_util.dart';
import 'sync_controller.dart';
import 'sync_models.dart';

final supabaseSyncServiceProvider = Provider<SupabaseSyncService>(
  (ref) => SupabaseSyncService(ref),
);

class RemoteJoinOutcome {
  const RemoteJoinOutcome({required this.outcome, this.workspaceId, this.role});

  final String outcome;
  final String? workspaceId;
  final WorkspaceRole? role;
}

class RemoteLookupResult {
  const RemoteLookupResult({
    required this.found,
    this.workspace,
    this.memberCount = 0,
    this.existingMemberStatus,
    this.pendingRequest = false,
  });

  final bool found;
  final SpiritualWorkspace? workspace;
  final int memberCount;
  final String? existingMemberStatus;
  final bool pendingRequest;
}

class SupabaseSyncService {
  SupabaseSyncService(this._ref);

  final Ref _ref;
  Future<bool>? _inFlight;

  SupabaseHttpClient get _client => _ref.read(supabaseHttpClientProvider);

  bool get _canSync {
    final env = _ref.read(backendEnvironmentProvider);
    final session = _ref.read(authControllerProvider).session;
    return env.canUseSupabase &&
        session.isAuthenticated &&
        isValidUuid(session.user?.id);
  }

  String? get _currentUserId =>
      _ref.read(authControllerProvider).session.user?.id;

  Future<bool> syncAll({bool pullRemote = true}) {
    if (!_canSync) return Future.value(false);
    return _inFlight ??= _runSync(pullRemote: pullRemote).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<bool> _runSync({required bool pullRemote}) async {
    final uid = _currentUserId;
    if (uid == null) return false;
    final syncCtrl = _ref.read(syncControllerProvider.notifier);
    syncCtrl.setSyncing(true);
    try {
      await _pushPending(uid);
      if (pullRemote) {
        await _pullAll(uid);
      }
      return true;
    } on ApiException {
      return false;
    } on Object {
      return false;
    } finally {
      syncCtrl.setSyncing(false);
    }
  }

  // ------------------------------------------------------------------ Push

  Future<void> _pushPending(String uid) async {
    final syncCtrl = _ref.read(syncControllerProvider.notifier);
    final pending = _ref
        .read(syncControllerProvider)
        .items
        .where((item) => item.status == SyncItemStatus.pending)
        .toList();
    pending.sort(
      (a, b) => _pushPriority(
        a.operationType,
      ).compareTo(_pushPriority(b.operationType)),
    );

    for (final item in pending) {
      try {
        await _dispatchOperation(uid, item);
        await syncCtrl.markItemResult(item.id, success: true);
      } on ApiException catch (error) {
        if (error.code == ApiErrorCode.networkUnavailable ||
            error.code == ApiErrorCode.timeout) {
          rethrow;
        }
        await syncCtrl.markItemResult(
          item.id,
          success: false,
          error: '${error.code.name}:${error.statusCode ?? ''}',
        );
      } on Object catch (error) {
        await syncCtrl.markItemResult(
          item.id,
          success: false,
          error: error.toString(),
        );
      }
    }
  }

  int _pushPriority(SyncOperationType type) => switch (type) {
    SyncOperationType.workspaceUpsert => 0,
    SyncOperationType.memberMutation => 1,
    SyncOperationType.joinDecision => 1,
    SyncOperationType.invitationCreate => 1,
    SyncOperationType.campaignUpsert => 2,
    SyncOperationType.completedJapSession => 3,
    SyncOperationType.workspaceContribution => 4,
    SyncOperationType.campaignContribution => 4,
    SyncOperationType.postCreation => 5,
    SyncOperationType.postModeration => 5,
    SyncOperationType.commentCreation => 6,
    SyncOperationType.reactionUpdate => 7,
    SyncOperationType.reportCreation => 7,
    SyncOperationType.eventUpsert => 5,
    SyncOperationType.eventRegistration => 6,
    SyncOperationType.libraryUpsert => 5,
    SyncOperationType.savedLibraryState => 6,
    SyncOperationType.notificationRead => 8,
    SyncOperationType.settingsUpsert => 8,
  };

  Future<void> _dispatchOperation(String uid, SyncQueueItem item) async {
    final p = item.payload;
    switch (item.operationType) {
      case SyncOperationType.workspaceUpsert:
        final ws = SpiritualWorkspace.fromJson(p);
        await _client.rpc(
          'create_workspace_with_owner',
          params: {
            'p_id': deterministicUuid(ws.id),
            'p_code': ws.code,
            'p_name': ws.name,
            'p_short_name': ws.shortName,
            'p_type': ws.type.name.toUpperCase(),
            'p_settings_json': _workspaceSettingsToJson(ws),
          },
        );
      case SyncOperationType.completedJapSession:
        final entry = JapHistoryEntry.fromJson(p);
        await _client.upsert('jap_sessions', {
          'id': deterministicUuid(entry.id),
          'client_id': entry.id,
          'user_id': uid,
          'workspace_id': entry.workspaceId == null
              ? null
              : deterministicUuid(entry.workspaceId!),
          'started_at': entry.startedAt.toUtc().toIso8601String(),
          'ended_at': entry.endedAt.toUtc().toIso8601String(),
          'total_jap': entry.totalJap,
          'completed_malas': entry.completedMalas,
          'duration_ms': entry.durationMs,
          'metadata': {
            'japId': entry.japId,
            'japName': entry.japName,
            'mantraText': entry.mantraText,
            'beadTarget': entry.beadTarget,
            'sessionType': entry.sessionType.name,
            'voiceLanguage': entry.voiceLanguage?.name,
            'voiceId': entry.voiceId,
          },
        }, onConflict: 'client_id');
      case SyncOperationType.workspaceContribution:
      case SyncOperationType.campaignContribution:
        final c = CampaignContribution.fromJson(p);
        await _client.upsert('campaign_contributions', {
          'id': deterministicUuid(c.id),
          'campaign_id': c.campaignId == null
              ? null
              : deterministicUuid(c.campaignId!),
          'workspace_id': deterministicUuid(c.workspaceId),
          'user_id': uid,
          'jap_session_id': c.sessionId == null
              ? null
              : deterministicUuid(c.sessionId!),
          'total_jap': c.japCount,
          'approved_at': c.approvedAt?.toUtc().toIso8601String(),
          'created_at': c.contributedAt.toUtc().toIso8601String(),
          'metadata': {
            'completedMalas': c.completedMalas,
            'durationMs': c.durationMs,
            'source': c.source.name,
            'status': c.status.name,
            'isAnonymous': c.isAnonymous,
            'note': c.note,
            'approvedBy': c.approvedBy,
            'rawId': c.id,
          },
        }, onConflict: 'id');
      case SyncOperationType.campaignUpsert:
        final campaign = JapCampaign.fromJson(p);
        await _client.upsert('jap_campaigns', {
          'id': deterministicUuid(campaign.id),
          'workspace_id': deterministicUuid(campaign.workspaceId),
          'name': campaign.name,
          'status': _dbCampaignStatus(campaign.status),
          'target_jap': campaign.groupTarget,
          'start_at': campaign.startAt.toUtc().toIso8601String(),
          'end_at': campaign.endAt.toUtc().toIso8601String(),
          'created_by_id': isValidUuid(campaign.createdBy)
              ? campaign.createdBy
              : uid,
          'settings_json': {
            'description': campaign.description,
            'japId': campaign.japId,
            'japName': campaign.japName,
            'mantraText': campaign.mantraText,
            'beadTarget': campaign.beadTarget,
            'individualTarget': campaign.individualTarget,
            'contributionType': campaign.contributionType.name,
            'publicProgress': campaign.publicProgress,
            'leaderboardEnabled': campaign.leaderboardEnabled,
            'anonymousAllowed': campaign.anonymousAllowed,
            'autoCountEnabled': campaign.autoCountEnabled,
            'approvalRequired': campaign.approvalRequired,
            'manualEntryAllowed': campaign.manualEntryAllowed,
            'localStatus': campaign.status.name,
          },
        }, onConflict: 'id');
      case SyncOperationType.memberMutation:
        final workspaceId = p['workspaceId'] as String?;
        final targetUserId = p['userId'] as String?;
        if (workspaceId == null ||
            targetUserId == null ||
            !isValidUuid(targetUserId)) {
          return;
        }
        await _client.upsert('workspace_members', {
          'id': deterministicUuid(
            p['id'] as String? ?? '${workspaceId}_$targetUserId',
          ),
          'workspace_id': deterministicUuid(workspaceId),
          'user_id': targetUserId,
          'role': (p['role'] as String? ?? 'member').toUpperCase(),
          'status': _dbMemberStatus(p['status'] as String? ?? 'active'),
        }, onConflict: 'workspace_id,user_id');
      case SyncOperationType.joinDecision:
        await _client.rpc(
          'decide_join_request',
          params: {
            'p_request_id': deterministicUuid(item.entityId),
            'p_approve': p['approve'] == true,
            'p_reason': p['reason'],
          },
        );
      case SyncOperationType.invitationCreate:
        final workspaceId = p['workspaceId'] as String?;
        if (workspaceId == null) return;
        await _client.upsert('workspace_invitations', {
          'id': deterministicUuid(item.entityId),
          'workspace_id': deterministicUuid(workspaceId),
          'identifier': p['identifier'],
          'identifier_type': p['identifierType'] ?? 'email',
          'role': (p['role'] as String? ?? 'member').toUpperCase(),
          'status': _dbInvitationStatus(p['status'] as String? ?? 'pending'),
          'invited_by_id': uid,
          'expires_at': p['expiresAt'],
        }, onConflict: 'id');
      case SyncOperationType.postCreation:
      case SyncOperationType.postModeration:
        final post = WorkspacePost.fromJson(p);
        await _client.upsert('community_posts', {
          'id': deterministicUuid(post.id),
          'workspace_id': deterministicUuid(post.workspaceId),
          'author_id': isValidUuid(post.authorMemberId)
              ? post.authorMemberId
              : uid,
          'status': _dbPostStatus(post.status),
          'type': post.type.name,
          'body': post.text,
          'media_json': {
            'authorName': post.authorName,
            'authorRole': post.authorRole.name,
            'isPinned': post.isPinned,
            'isImportant': post.isImportant,
            'commentsEnabled': post.commentsEnabled,
            'reviewedBy': post.reviewedBy,
            'reviewedAt': post.reviewedAt?.toIso8601String(),
          },
        }, onConflict: 'id');
      case SyncOperationType.commentCreation:
        final comment = WorkspaceComment.fromJson(p);
        await _client.upsert('community_comments', {
          'id': deterministicUuid(comment.id),
          'post_id': deterministicUuid(comment.postId),
          'author_id': isValidUuid(comment.authorMemberId)
              ? comment.authorMemberId
              : uid,
          'body': comment.text,
          'status': _dbCommentStatus(comment.status),
        }, onConflict: 'id');
      case SyncOperationType.reactionUpdate:
        final postId = deterministicUuid(p['postId'] as String? ?? '');
        final type = p['type'] as String?;
        final active = p['active'] == true;
        if (!active || type == null) {
          await _client.delete(
            'community_reactions',
            match: {'post_id': 'eq.$postId', 'user_id': 'eq.$uid'},
          );
        } else {
          await _client.delete(
            'community_reactions',
            match: {'post_id': 'eq.$postId', 'user_id': 'eq.$uid'},
          );
          await _client.upsert('community_reactions', {
            'id': deterministicUuid('${postId}_${uid}_$type'),
            'post_id': postId,
            'user_id': uid,
            'type': type.toUpperCase(),
          }, onConflict: 'post_id,user_id,type');
        }
      case SyncOperationType.reportCreation:
        final report = CommunityReport.fromJson(p);
        await _client.upsert('community_reports', {
          'id': deterministicUuid(report.id),
          'post_id': report.contentType == ReportContentType.post
              ? deterministicUuid(report.contentId)
              : null,
          'comment_id': report.contentType == ReportContentType.comment
              ? deterministicUuid(report.contentId)
              : null,
          'reporter_id': uid,
          'reason': '${report.reason.name}:${report.note ?? ''}',
          'status': _dbReportStatus(report.status),
        }, onConflict: 'id');
      case SyncOperationType.eventUpsert:
        final event = WorkspaceEvent.fromJson(p);
        await _client.upsert('workspace_events', {
          'id': deterministicUuid(event.id),
          'workspace_id': deterministicUuid(event.workspaceId),
          'title': event.title,
          'starts_at': event.startDateTime.toUtc().toIso8601String(),
          'ends_at': event.endDateTime?.toUtc().toIso8601String(),
          'capacity': event.capacity,
          'venue': event.venueName,
          'online_url': event.onlineLink,
          'created_by_id': isValidUuid(event.createdBy) ? event.createdBy : uid,
          'status': event.status.name.toUpperCase(),
          'settings_json': {
            'shortDescription': event.shortDescription,
            'type': event.type.name,
            'address': event.address,
            'registrationEnabled': event.registrationEnabled,
            'familyRegistrationEnabled': event.familyRegistrationEnabled,
            'attendanceEnabled': event.attendanceEnabled,
          },
        }, onConflict: 'id');
      case SyncOperationType.eventRegistration:
        final reg = EventRegistration.fromJson(p);
        await _client.upsert('event_registrations', {
          'id': deterministicUuid(reg.id),
          'event_id': deterministicUuid(reg.eventId),
          'user_id': isValidUuid(reg.memberId) ? reg.memberId : uid,
          'status': _dbRegStatus(reg.status),
        }, onConflict: 'event_id,user_id');
      case SyncOperationType.libraryUpsert:
        final content = SpiritualContent.fromJson(p);
        await _client.upsert('spiritual_contents', {
          'id': deterministicUuid(content.id),
          'workspace_id': content.workspaceId == null
              ? null
              : deterministicUuid(content.workspaceId!),
          'title': content.title,
          'category': content.category.name,
          'language': content.language.name,
          'text_content': content.textContent,
          'video_url': content.videoUrl,
          'is_official': content.isOfficial,
          'media_json': {
            'deityOrTopic': content.deityOrTopic,
            'shortDescription': content.shortDescription,
            'durationSeconds': content.durationSeconds,
            'sourceName': content.sourceName,
            'speakerName': content.speakerName,
            'isFeatured': content.isFeatured,
            'status': content.status.name,
            'createdBy': content.createdBy,
          },
        }, onConflict: 'id');
      case SyncOperationType.savedLibraryState:
        final contentId = deterministicUuid(item.entityId);
        final saved = p['saved'] == true;
        if (saved) {
          await _client.upsert('saved_contents', {
            'id': deterministicUuid('${uid}_$contentId'),
            'user_id': uid,
            'content_id': contentId,
          }, onConflict: 'user_id,content_id');
        } else {
          await _client.delete(
            'saved_contents',
            match: {'user_id': 'eq.$uid', 'content_id': 'eq.$contentId'},
          );
        }
      case SyncOperationType.notificationRead:
        await _client.update(
          'notifications',
          match: {'id': 'eq.${deterministicUuid(item.entityId)}'},
          body: {'read_at': DateTime.now().toUtc().toIso8601String()},
        );
      case SyncOperationType.settingsUpsert:
        await _client.upsert('user_settings', {
          'user_id': uid,
          'language': p['language'] ?? 'en',
          'appearance_json': p['appearance'] ?? const {},
          'notification_prefs_json': p['notificationPrefs'] ?? const {},
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id');
    }
  }

  // ------------------------------------------------------------------ Pull

  Future<void> _pullAll(String uid) async {
    final sessionsFuture = _client.select(
      'jap_sessions',
      query: {'user_id': 'eq.$uid', 'order': 'started_at.desc', 'limit': '250'},
    );
    final myMembershipsFuture = _client.select(
      'workspace_members',
      query: {'user_id': 'eq.$uid'},
    );
    final workspacesFuture = _client.select(
      'workspaces',
      query: {'status': 'eq.ACTIVE', 'order': 'updated_at.desc'},
    );
    final libraryFuture = _client.select(
      'spiritual_contents',
      query: {'order': 'updated_at.desc', 'limit': '200'},
    );
    final savedFuture = _client.select(
      'saved_contents',
      query: {'user_id': 'eq.$uid'},
    );
    final notificationsFuture = _client.select(
      'notifications',
      query: {'user_id': 'eq.$uid', 'order': 'created_at.desc', 'limit': '100'},
    );

    final results = await Future.wait<Object?>([
      sessionsFuture,
      myMembershipsFuture,
      workspacesFuture,
      libraryFuture,
      savedFuture,
      notificationsFuture,
    ]);

    final sessionRows = results[0] as List<Map<String, Object?>>;
    final workspaceRows = results[2] as List<Map<String, Object?>>;
    final libraryRows = results[3] as List<Map<String, Object?>>;
    final savedRows = results[4] as List<Map<String, Object?>>;
    final notificationRows = results[5] as List<Map<String, Object?>>;

    // Merge sessions first.
    final remoteSessions = [
      for (final row in sessionRows) _sessionFromRow(row),
    ];
    _ref
        .read(japHistoryControllerProvider.notifier)
        .mergeFromRemote(remoteSessions);

    // Merge workspaces.
    final workspaces = [
      for (final row in workspaceRows) _workspaceFromRow(row),
    ];
    _ref.read(workspaceControllerProvider.notifier).mergeFromRemote(workspaces);

    final wsIds = [for (final ws in workspaces) ws.id];
    if (wsIds.isNotEmpty) {
      final inFilter = 'in.(${wsIds.join(',')})';
      final wsResults = await Future.wait<List<Map<String, Object?>>>([
        _client.select('workspace_members', query: {'workspace_id': inFilter}),
        _client.select(
          'workspace_join_requests',
          query: {'workspace_id': inFilter},
        ),
        _client.select(
          'workspace_invitations',
          query: {'workspace_id': inFilter},
        ),
        _client.select('jap_campaigns', query: {'workspace_id': inFilter}),
        _client.select(
          'campaign_contributions',
          query: {'workspace_id': inFilter, 'order': 'created_at.desc'},
        ),
        _client.select(
          'community_posts',
          query: {'workspace_id': inFilter, 'order': 'created_at.desc'},
        ),
        _client.select(
          'workspace_events',
          query: {'workspace_id': inFilter, 'order': 'starts_at.asc'},
        ),
      ]);

      final memberRows = wsResults[0];
      final requestRows = wsResults[1];
      final inviteRows = wsResults[2];
      final campaignRows = wsResults[3];
      final contribRows = wsResults[4];
      final postRows = wsResults[5];
      final eventRows = wsResults[6];

      // Fetch co-member profile display names.
      final userIds = <String>{
        for (final m in memberRows)
          if (m['user_id'] is String) m['user_id'] as String,
        for (final r in requestRows)
          if (r['user_id'] is String) r['user_id'] as String,
      };
      final profileById = <String, Map<String, Object?>>{};
      if (userIds.isNotEmpty) {
        final profiles = await _client.select(
          'profiles',
          query: {
            'id': 'in.(${userIds.join(',')})',
            'select': 'id,full_name,email,mobile',
          },
        );
        for (final p in profiles) {
          final id = p['id'] as String?;
          if (id != null) profileById[id] = p;
        }
      }

      _ref
          .read(membershipControllerProvider.notifier)
          .mergeFromRemote(
            members: [
              for (final m in memberRows) _memberFromRow(m, profileById),
            ],
            requests: [
              for (final r in requestRows) _requestFromRow(r, profileById),
            ],
            invitations: [for (final i in inviteRows) _invitationFromRow(i)],
          );

      _ref
          .read(campaignControllerProvider.notifier)
          .mergeFromRemote(
            campaigns: [for (final c in campaignRows) _campaignFromRow(c)],
            contributions: [
              for (final cc in contribRows) _contributionFromRow(cc),
            ],
          );

      final postWorkspaceById = <String, String>{
        for (final p in postRows)
          if (p['id'] is String && p['workspace_id'] is String)
            p['id'] as String: p['workspace_id'] as String,
      };
      final postIds = postWorkspaceById.keys.toList();
      List<Map<String, Object?>> commentRows = const [];
      List<Map<String, Object?>> reactionRows = const [];
      List<Map<String, Object?>> reportRows = const [];
      if (postIds.isNotEmpty) {
        final postIn = 'in.(${postIds.join(',')})';
        final communitySub = await Future.wait<List<Map<String, Object?>>>([
          _client.select('community_comments', query: {'post_id': postIn}),
          _client.select('community_reactions', query: {'post_id': postIn}),
          _client.select('community_reports', query: {'post_id': postIn}),
        ]);
        commentRows = communitySub[0];
        reactionRows = communitySub[1];
        reportRows = communitySub[2];
      }
      _ref
          .read(communityControllerProvider.notifier)
          .mergeFromRemote(
            posts: [for (final p in postRows) _postFromRow(p, profileById)],
            comments: [
              for (final c in commentRows)
                _commentFromRow(c, profileById, postWorkspaceById),
            ],
            reactions: [
              for (final r in reactionRows)
                _reactionFromRow(r, postWorkspaceById),
            ],
            reports: [
              for (final rep in reportRows)
                _reportFromRow(rep, postWorkspaceById),
            ],
          );

      final eventWorkspaceById = <String, String>{
        for (final e in eventRows)
          if (e['id'] is String && e['workspace_id'] is String)
            e['id'] as String: e['workspace_id'] as String,
      };
      final eventIds = eventWorkspaceById.keys.toList();
      List<Map<String, Object?>> regRows = const [];
      if (eventIds.isNotEmpty) {
        regRows = await _client.select(
          'event_registrations',
          query: {'event_id': 'in.(${eventIds.join(',')})'},
        );
      }
      _ref
          .read(eventControllerProvider.notifier)
          .mergeFromRemote(
            events: [for (final e in eventRows) _eventFromRow(e)],
            registrations: [
              for (final r in regRows)
                _registrationFromRow(r, eventWorkspaceById),
            ],
          );
    }

    _ref
        .read(libraryControllerProvider.notifier)
        .mergeFromRemote(
          remoteContent: [for (final c in libraryRows) _libraryFromRow(c)],
          savedIds: {
            for (final s in savedRows)
              if (s['content_id'] is String) s['content_id'] as String,
          },
        );

    _ref.read(notificationControllerProvider.notifier).mergeFromRemote([
      for (final n in notificationRows) _notificationFromRow(n),
    ]);
  }

  // ------------------------------------------------------------- Direct RPCs

  Future<RemoteLookupResult?> lookupWorkspaceByCode(String code) async {
    if (!_canSync) return null;
    try {
      final raw = await _client.rpc(
        'lookup_workspace_by_code',
        params: {'p_code': code},
      );
      if (raw is! Map) return null;
      final map = raw.cast<String, Object?>();
      if (map['found'] != true || map['workspace'] is! Map) {
        return const RemoteLookupResult(found: false);
      }
      final wsRow = (map['workspace'] as Map).cast<String, Object?>();
      return RemoteLookupResult(
        found: true,
        workspace: _workspaceFromRow(wsRow),
        memberCount: (map['member_count'] as num?)?.toInt() ?? 0,
        existingMemberStatus: map['existing_member_status'] as String?,
        pendingRequest: map['pending_request'] == true,
      );
    } on Object {
      return null;
    }
  }

  Future<RemoteJoinOutcome?> joinWorkspaceByCode(String code) async {
    if (!_canSync) return null;
    try {
      final raw = await _client.rpc(
        'join_workspace_by_code',
        params: {'p_code': code},
      );
      if (raw is! Map) return null;
      final map = raw.cast<String, Object?>();
      final outcome = map['outcome'] as String? ?? 'not_found';
      final wsId = map['workspace_id'] as String?;
      final roleRaw = (map['role'] as String? ?? 'MEMBER').toLowerCase();
      final role = WorkspaceRole.values.firstWhere(
        (r) => r.name == roleRaw,
        orElse: () => WorkspaceRole.member,
      );
      if (outcome == 'joined' ||
          outcome == 'requested' ||
          outcome == 'already_member') {
        await syncAll(pullRemote: true);
      }
      return RemoteJoinOutcome(outcome: outcome, workspaceId: wsId, role: role);
    } on Object {
      return null;
    }
  }

  Future<Map<String, Object?>?> fetchWorldDashboardStats() async {
    if (!_canSync) return null;
    try {
      final raw = await _client.rpc('get_world_dashboard_stats');
      return raw is Map ? raw.cast<String, Object?>() : null;
    } on Object {
      return null;
    }
  }

  // ------------------------------------------------------------- Super Admin

  Future<Map<String, Object?>?> adminPlatformOverview() async {
    if (!_canSync) return null;
    final raw = await _client.rpc('admin_platform_overview');
    return raw is Map ? raw.cast<String, Object?>() : null;
  }

  Future<List<Map<String, Object?>>> adminListUsers() => _client.select(
    'profiles',
    query: {
      'select': 'id,full_name,email,mobile,platform_role,status,created_at',
      'order': 'created_at.desc',
      'limit': '100',
    },
  );

  Future<void> adminSetUserStatus(String userId, String status) => _client.rpc(
    'admin_set_user_status',
    params: {'p_target_user_id': userId, 'p_status': status},
  );

  Future<List<Map<String, Object?>>> adminListWorkspaces() => _client.select(
    'workspaces',
    query: {
      'select': 'id,code,name,type,status,owner_id,created_at',
      'order': 'created_at.desc',
      'limit': '100',
    },
  );

  Future<void> adminSetWorkspaceStatus(String workspaceId, String status) =>
      _client.rpc(
        'admin_set_workspace_status',
        params: {'p_workspace_id': workspaceId, 'p_status': status},
      );

  Future<List<Map<String, Object?>>> adminListReports() => _client.select(
    'community_reports',
    query: {'order': 'created_at.desc', 'limit': '100'},
  );

  Future<void> adminResolveReport(
    String reportId,
    String status, {
    bool hideTarget = false,
  }) => _client.rpc(
    'admin_resolve_report',
    params: {
      'p_report_id': reportId,
      'p_status': status,
      'p_hide_target': hideTarget,
    },
  );

  Future<List<Map<String, Object?>>> adminListAuditLogs() => _client.select(
    'audit_logs',
    query: {'order': 'created_at.desc', 'limit': '100'},
  );

  // ------------------------------------------------------------- Row Mappers

  Map<String, Object?> _workspaceSettingsToJson(SpiritualWorkspace ws) => {
    'primaryLanguage': ws.primaryLanguage,
    'description': ws.description,
    'address': ws.address,
    'city': ws.city,
    'state': ws.state,
    'country': ws.country,
    'pincode': ws.pincode,
    'landmark': ws.landmark,
    'mainDeityOrFocus': ws.mainDeityOrFocus,
    'founderName': ws.founderName,
    'leaderName': ws.leaderName,
    'establishmentYear': ws.establishmentYear,
    'contactMobile': ws.contactMobile,
    'email': ws.email,
    'website': ws.website,
    'openingTime': ws.openingTime,
    'closingTime': ws.closingTime,
    'joiningMode': ws.joiningMode.name,
    'allowCodeJoin': ws.allowCodeJoin,
    'allowQrJoin': ws.allowQrJoin,
    'showMemberCount': ws.showMemberCount,
    'showJapCount': ws.showJapCount,
    'memberLimit': ws.memberLimit,
    'ownerName': ws.ownerName,
  };

  SpiritualWorkspace _workspaceFromRow(Map<String, Object?> row) {
    final s = row['settings_json'] is Map
        ? (row['settings_json'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    final typeRaw = (row['type'] as String? ?? 'mandir').toLowerCase();
    final joiningRaw = (s['joiningMode'] as String? ?? 'autoEntry');
    return SpiritualWorkspace(
      id: row['id'] as String,
      code: (row['code'] as String? ?? '').padLeft(16, '0'),
      name: row['name'] as String? ?? 'Workspace',
      shortName: row['short_name'] as String?,
      type: WorkspaceType.values.firstWhere(
        (t) => t.name.toLowerCase() == typeRaw,
        orElse: () => WorkspaceType.mandir,
      ),
      primaryLanguage: s['primaryLanguage'] as String? ?? 'en',
      description: s['description'] as String?,
      address: s['address'] as String?,
      city: s['city'] as String?,
      state: s['state'] as String?,
      country: s['country'] as String?,
      pincode: s['pincode'] as String?,
      landmark: s['landmark'] as String?,
      mainDeityOrFocus: s['mainDeityOrFocus'] as String?,
      founderName: s['founderName'] as String?,
      leaderName: s['leaderName'] as String?,
      establishmentYear: (s['establishmentYear'] as num?)?.toInt(),
      contactMobile: s['contactMobile'] as String?,
      email: s['email'] as String?,
      website: s['website'] as String?,
      openingTime: s['openingTime'] as String?,
      closingTime: s['closingTime'] as String?,
      joiningMode: WorkspaceJoiningMode.values.firstWhere(
        (m) => m.name == joiningRaw,
        orElse: () => WorkspaceJoiningMode.autoEntry,
      ),
      allowCodeJoin: s['allowCodeJoin'] as bool? ?? true,
      allowQrJoin: s['allowQrJoin'] as bool? ?? true,
      showMemberCount: s['showMemberCount'] as bool? ?? true,
      showJapCount: s['showJapCount'] as bool? ?? true,
      memberLimit: (s['memberLimit'] as num?)?.toInt(),
      ownerId: row['owner_id'] as String? ?? '',
      ownerName: s['ownerName'] as String? ?? 'Owner',
      ownerRole: WorkspaceRole.owner,
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(row['updated_at'] as String? ?? '') ??
          DateTime.now(),
      status: WorkspaceStatus.active,
    );
  }

  WorkspaceMember _memberFromRow(
    Map<String, Object?> row,
    Map<String, Map<String, Object?>> profiles,
  ) {
    final userId = row['user_id'] as String;
    final profile = profiles[userId];
    final roleRaw = (row['role'] as String? ?? 'MEMBER').toLowerCase();
    final statusRaw = (row['status'] as String? ?? 'ACTIVE').toLowerCase();
    return WorkspaceMember(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String,
      userId: userId,
      displayName: (profile?['full_name'] as String?) ?? 'DigiMala Member',
      email: profile?['email'] as String?,
      mobile: profile?['mobile'] as String?,
      role: WorkspaceRole.values.firstWhere(
        (r) => r.name == roleRaw,
        orElse: () => WorkspaceRole.member,
      ),
      status: WorkspaceMemberStatus.values.firstWhere(
        (s) => s.name == statusRaw,
        orElse: () => WorkspaceMemberStatus.active,
      ),
      joinedAt:
          DateTime.tryParse(row['joined_at'] as String? ?? '') ??
          DateTime.now(),
      source: WorkspaceMemberSource.codeJoin,
    );
  }

  WorkspaceJoinRequest _requestFromRow(
    Map<String, Object?> row,
    Map<String, Map<String, Object?>> profiles,
  ) {
    final userId = row['user_id'] as String;
    final profile = profiles[userId];
    final statusRaw = (row['status'] as String? ?? 'PENDING').toLowerCase();
    return WorkspaceJoinRequest(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String,
      userId: userId,
      displayName: (profile?['full_name'] as String?) ?? 'DigiMala User',
      email: profile?['email'] as String?,
      mobile: profile?['mobile'] as String?,
      requestedAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
      status: JoinRequestStatus.values.firstWhere(
        (s) => s.name == statusRaw,
        orElse: () => JoinRequestStatus.pending,
      ),
      reviewedAt: DateTime.tryParse(row['decided_at'] as String? ?? ''),
      reviewedBy: row['decided_by_id'] as String?,
      rejectionReason: row['reason'] as String?,
    );
  }

  WorkspaceInvitation _invitationFromRow(Map<String, Object?> row) {
    final roleRaw = (row['role'] as String? ?? 'MEMBER').toLowerCase();
    final statusRaw = (row['status'] as String? ?? 'PENDING').toLowerCase();
    final idTypeRaw = (row['identifier_type'] as String? ?? 'email');
    return WorkspaceInvitation(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String,
      identifierType: InvitationIdentifierType.values.firstWhere(
        (t) => t.name == idTypeRaw,
        orElse: () => InvitationIdentifierType.email,
      ),
      identifier: row['identifier'] as String? ?? '',
      role: WorkspaceRole.values.firstWhere(
        (r) => r.name == roleRaw,
        orElse: () => WorkspaceRole.member,
      ),
      status: InvitationStatus.values.firstWhere(
        (s) => s.name == statusRaw,
        orElse: () => InvitationStatus.pending,
      ),
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
      expiresAt: DateTime.tryParse(row['expires_at'] as String? ?? ''),
      createdBy: row['invited_by_id'] as String? ?? '',
    );
  }

  JapHistoryEntry _sessionFromRow(Map<String, Object?> row) {
    final meta = row['metadata'] is Map
        ? (row['metadata'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    final startedAt =
        DateTime.tryParse(row['started_at'] as String? ?? '') ?? DateTime.now();
    final endedAt =
        DateTime.tryParse(row['ended_at'] as String? ?? '') ?? startedAt;
    return JapHistoryEntry(
      id: (row['client_id'] as String?) ?? (row['id'] as String),
      japId: meta['japId'] as String? ?? 'ram_naam',
      japName: meta['japName'] as String? ?? 'Ram Naam',
      mantraText: meta['mantraText'] as String? ?? 'राम',
      beadTarget: (meta['beadTarget'] as num?)?.toInt() ?? 108,
      totalJap: (row['total_jap'] as num?)?.toInt() ?? 0,
      completedMalas: (row['completed_malas'] as num?)?.toInt() ?? 0,
      durationMs: (row['duration_ms'] as num?)?.toInt() ?? 0,
      startedAt: startedAt.toLocal(),
      endedAt: endedAt.toLocal(),
      sessionType: (meta['sessionType'] as String?) == 'workspace'
          ? JapSessionType.workspace
          : JapSessionType.personal,
      voiceLanguage: VoiceLanguage.values.cast<VoiceLanguage?>().firstWhere(
        (v) => v?.name == meta['voiceLanguage'],
        orElse: () => null,
      ),
      voiceId: meta['voiceId'] as String?,
      workspaceId: row['workspace_id'] as String?,
    );
  }

  JapCampaign _campaignFromRow(Map<String, Object?> row) {
    final s = row['settings_json'] is Map
        ? (row['settings_json'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    final statusName =
        (s['localStatus'] as String?) ??
        (row['status'] as String? ?? 'ACTIVE').toLowerCase();
    return JapCampaign(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String,
      name: row['name'] as String? ?? 'Campaign',
      description: s['description'] as String?,
      japId: s['japId'] as String? ?? 'ram_naam',
      japName: s['japName'] as String? ?? 'Ram Naam',
      mantraText: s['mantraText'] as String? ?? 'राम',
      beadTarget: (s['beadTarget'] as num?)?.toInt() ?? 108,
      groupTarget: (row['target_jap'] as num?)?.toInt() ?? 10800,
      individualTarget: (s['individualTarget'] as num?)?.toInt(),
      startAt:
          DateTime.tryParse(row['start_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      endAt:
          DateTime.tryParse(row['end_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      status: CampaignStatus.values.firstWhere(
        (st) => st.name == statusName,
        orElse: () => CampaignStatus.active,
      ),
      contributionType: CampaignContributionType.values.firstWhere(
        (t) => t.name == s['contributionType'],
        orElse: () => CampaignContributionType.anyJap,
      ),
      publicProgress: s['publicProgress'] as bool? ?? true,
      leaderboardEnabled: s['leaderboardEnabled'] as bool? ?? true,
      anonymousAllowed: s['anonymousAllowed'] as bool? ?? true,
      autoCountEnabled: s['autoCountEnabled'] as bool? ?? true,
      approvalRequired: s['approvalRequired'] as bool? ?? false,
      manualEntryAllowed: s['manualEntryAllowed'] as bool? ?? true,
      createdBy: row['created_by_id'] as String? ?? '',
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(row['updated_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  CampaignContribution _contributionFromRow(Map<String, Object?> row) {
    final m = row['metadata'] is Map
        ? (row['metadata'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    final approvedAt = DateTime.tryParse(row['approved_at'] as String? ?? '');
    final statusName =
        m['status'] as String? ?? (approvedAt != null ? 'approved' : 'pending');
    return CampaignContribution(
      id: (m['rawId'] as String?) ?? (row['id'] as String),
      campaignId: row['campaign_id'] as String?,
      workspaceId: row['workspace_id'] as String? ?? '',
      memberId: row['user_id'] as String? ?? '',
      sessionId: row['jap_session_id'] as String?,
      japCount: (row['total_jap'] as num?)?.toInt() ?? 0,
      completedMalas: (m['completedMalas'] as num?)?.toInt() ?? 0,
      durationMs: (m['durationMs'] as num?)?.toInt() ?? 0,
      source: ContributionSource.values.firstWhere(
        (s) => s.name == m['source'],
        orElse: () => ContributionSource.malaSession,
      ),
      status: ContributionStatus.values.firstWhere(
        (s) => s.name == statusName,
        orElse: () => ContributionStatus.approved,
      ),
      isAnonymous: m['isAnonymous'] as bool? ?? false,
      note: m['note'] as String?,
      contributedAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      approvedAt: approvedAt?.toLocal(),
      approvedBy: m['approvedBy'] as String?,
    );
  }

  WorkspacePost _postFromRow(
    Map<String, Object?> row,
    Map<String, Map<String, Object?>> profiles,
  ) {
    final m = row['media_json'] is Map
        ? (row['media_json'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    final authorId = row['author_id'] as String? ?? '';
    final statusRaw = (row['status'] as String? ?? 'PUBLISHED').toLowerCase();
    final mappedStatus = statusRaw == 'deleted' ? 'removed' : statusRaw;
    return WorkspacePost(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String,
      authorMemberId: authorId,
      authorName:
          (m['authorName'] as String?) ??
          (profiles[authorId]?['full_name'] as String?) ??
          'Member',
      authorRole: WorkspaceRole.values.firstWhere(
        (r) => r.name == m['authorRole'],
        orElse: () => WorkspaceRole.member,
      ),
      type: PostType.values.firstWhere(
        (t) => t.name == row['type'],
        orElse: () => PostType.text,
      ),
      text: row['body'] as String? ?? '',
      status: PostStatus.values.firstWhere(
        (s) => s.name == mappedStatus,
        orElse: () => PostStatus.published,
      ),
      isPinned: m['isPinned'] as bool? ?? false,
      isImportant: m['isImportant'] as bool? ?? false,
      commentsEnabled: m['commentsEnabled'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(row['updated_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      reviewedBy: m['reviewedBy'] as String?,
      reviewedAt: DateTime.tryParse(
        m['reviewedAt'] as String? ?? '',
      )?.toLocal(),
    );
  }

  WorkspaceComment _commentFromRow(
    Map<String, Object?> row,
    Map<String, Map<String, Object?>> profiles,
    Map<String, String> postWorkspaceById,
  ) {
    final authorId = row['author_id'] as String? ?? '';
    final postId = row['post_id'] as String;
    final statusRaw = (row['status'] as String? ?? 'PUBLISHED').toLowerCase();
    final mappedStatus = statusRaw == 'deleted' ? 'removed' : statusRaw;
    return WorkspaceComment(
      id: row['id'] as String,
      postId: postId,
      workspaceId: postWorkspaceById[postId] ?? '',
      authorMemberId: authorId,
      authorName: (profiles[authorId]?['full_name'] as String?) ?? 'Member',
      text: row['body'] as String? ?? '',
      status: CommentStatus.values.firstWhere(
        (s) => s.name == mappedStatus,
        orElse: () => CommentStatus.published,
      ),
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  PostReaction _reactionFromRow(
    Map<String, Object?> row,
    Map<String, String> postWorkspaceById,
  ) {
    final typeRaw = (row['type'] as String? ?? 'LIKE').toLowerCase();
    final postId = row['post_id'] as String;
    final memberId = row['user_id'] as String;
    return PostReaction(
      id: PostReaction.idFor(postId, memberId),
      workspaceId: postWorkspaceById[postId] ?? '',
      postId: postId,
      memberId: memberId,
      type: ReactionType.values.firstWhere(
        (t) => t.name == typeRaw,
        orElse: () => ReactionType.like,
      ),
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  CommunityReport _reportFromRow(
    Map<String, Object?> row,
    Map<String, String> postWorkspaceById,
  ) {
    final rawReason = row['reason'] as String? ?? 'other';
    final parts = rawReason.split(':');
    final reasonKey = parts.first;
    final note = parts.length > 1 ? parts.sublist(1).join(':') : null;
    final statusRaw = (row['status'] as String? ?? 'OPEN').toLowerCase();
    final mappedStatus = statusRaw == 'actioned' ? 'actionTaken' : statusRaw;
    final postId = row['post_id'] as String?;
    final commentId = row['comment_id'] as String?;
    return CommunityReport(
      id: row['id'] as String,
      workspaceId: postId == null ? '' : (postWorkspaceById[postId] ?? ''),
      contentType: commentId != null
          ? ReportContentType.comment
          : ReportContentType.post,
      contentId: commentId ?? postId ?? '',
      reporterMemberId: row['reporter_id'] as String? ?? '',
      reason: ReportReason.values.firstWhere(
        (r) => r.name == reasonKey,
        orElse: () => ReportReason.other,
      ),
      note: note?.isEmpty ?? true ? null : note,
      status: ReportStatus.values.firstWhere(
        (s) => s.name == mappedStatus,
        orElse: () => ReportStatus.open,
      ),
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      reviewedAt: DateTime.tryParse(
        row['reviewed_at'] as String? ?? '',
      )?.toLocal(),
    );
  }

  WorkspaceEvent _eventFromRow(Map<String, Object?> row) {
    final s = row['settings_json'] is Map
        ? (row['settings_json'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    final statusRaw = (row['status'] as String? ?? 'UPCOMING').toLowerCase();
    return WorkspaceEvent(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String,
      title: row['title'] as String? ?? 'Event',
      shortDescription: s['shortDescription'] as String?,
      type: WorkspaceEventType.values.firstWhere(
        (t) => t.name == s['type'],
        orElse: () => WorkspaceEventType.satsang,
      ),
      startDateTime:
          DateTime.tryParse(row['starts_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      endDateTime: DateTime.tryParse(
        row['ends_at'] as String? ?? '',
      )?.toLocal(),
      venueName: row['venue'] as String? ?? '',
      address: s['address'] as String?,
      onlineLink: row['online_url'] as String?,
      capacity: (row['capacity'] as num?)?.toInt(),
      registrationEnabled: s['registrationEnabled'] as bool? ?? true,
      familyRegistrationEnabled:
          s['familyRegistrationEnabled'] as bool? ?? false,
      attendanceEnabled: s['attendanceEnabled'] as bool? ?? true,
      status: EventStatus.values.firstWhere(
        (st) => st.name == statusRaw,
        orElse: () => EventStatus.upcoming,
      ),
      createdBy: row['created_by_id'] as String? ?? '',
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(row['updated_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  EventRegistration _registrationFromRow(
    Map<String, Object?> row,
    Map<String, String> eventWorkspaceById,
  ) {
    final statusRaw = (row['status'] as String? ?? 'REGISTERED').toLowerCase();
    final mappedStatus = switch (statusRaw) {
      'waitlist' => EventRegistrationStatus.waitlisted,
      'no_show' => EventRegistrationStatus.noShow,
      _ => EventRegistrationStatus.values.firstWhere(
        (s) => s.name == statusRaw,
        orElse: () => EventRegistrationStatus.registered,
      ),
    };
    final eventId = row['event_id'] as String;
    return EventRegistration(
      id: row['id'] as String,
      eventId: eventId,
      workspaceId: eventWorkspaceById[eventId] ?? '',
      memberId: row['user_id'] as String? ?? '',
      attendeeCount: 1,
      status: mappedStatus,
      registeredAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  SpiritualContent _libraryFromRow(Map<String, Object?> row) {
    final m = row['media_json'] is Map
        ? (row['media_json'] as Map).cast<String, Object?>()
        : const <String, Object?>{};
    return SpiritualContent(
      id: row['id'] as String,
      workspaceId: row['workspace_id'] as String?,
      title: row['title'] as String? ?? 'Content',
      category: ContentCategory.values.firstWhere(
        (c) => c.name == row['category'],
        orElse: () => ContentCategory.mantra,
      ),
      language: ContentLanguage.values.firstWhere(
        (l) => l.name == row['language'],
        orElse: () => ContentLanguage.sanskrit,
      ),
      deityOrTopic: m['deityOrTopic'] as String?,
      shortDescription: m['shortDescription'] as String?,
      textContent: row['text_content'] as String?,
      videoUrl: row['video_url'] as String?,
      durationSeconds: (m['durationSeconds'] as num?)?.toInt(),
      sourceName: m['sourceName'] as String?,
      speakerName: m['speakerName'] as String?,
      isOfficial: row['is_official'] as bool? ?? false,
      isFeatured: m['isFeatured'] as bool? ?? false,
      status: ContentStatus.values.firstWhere(
        (s) => s.name == m['status'],
        orElse: () => ContentStatus.active,
      ),
      createdBy: m['createdBy'] as String?,
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      updatedAt:
          DateTime.tryParse(row['updated_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }

  AppNotification _notificationFromRow(Map<String, Object?> row) {
    final catRaw = (row['category'] as String? ?? 'ANNOUNCEMENTS')
        .toLowerCase();
    final mappedCat = switch (catRaw) {
      'daily_jap' => NotificationCategory.dailyJap,
      'daily_goal' => NotificationCategory.dailyGoal,
      'workspace_updates' => NotificationCategory.workspaceUpdates,
      'join_approval' => NotificationCategory.joinApproval,
      'campaign_updates' => NotificationCategory.campaignUpdates,
      _ => NotificationCategory.values.firstWhere(
        (c) => c.name.toLowerCase() == catRaw,
        orElse: () => NotificationCategory.announcements,
      ),
    };
    return AppNotification(
      id: row['id'] as String,
      category: mappedCat,
      title: row['title'] as String? ?? 'DigiMala',
      body: row['body'] as String? ?? '',
      createdAt:
          DateTime.tryParse(row['created_at'] as String? ?? '')?.toLocal() ??
          DateTime.now(),
      isRead: row['read_at'] != null,
      route: row['route'] as String?,
    );
  }

  String _dbCampaignStatus(CampaignStatus s) => switch (s) {
    CampaignStatus.draft => 'DRAFT',
    CampaignStatus.paused => 'PAUSED',
    CampaignStatus.completed => 'COMPLETED',
    CampaignStatus.cancelled => 'CANCELLED',
    _ => 'ACTIVE',
  };

  String _dbMemberStatus(String s) => switch (s.toLowerCase()) {
    'pending' => 'PENDING',
    'suspended' => 'SUSPENDED',
    'removed' => 'REMOVED',
    _ => 'ACTIVE',
  };

  String _dbInvitationStatus(String s) => switch (s.toLowerCase()) {
    'accepted' => 'ACCEPTED',
    'cancelled' => 'CANCELLED',
    'expired' => 'EXPIRED',
    _ => 'PENDING',
  };

  String _dbPostStatus(PostStatus s) => switch (s) {
    PostStatus.pending => 'PENDING',
    PostStatus.hidden => 'HIDDEN',
    PostStatus.removed => 'DELETED',
    _ => 'PUBLISHED',
  };

  String _dbCommentStatus(CommentStatus s) => switch (s) {
    CommentStatus.hidden => 'HIDDEN',
    CommentStatus.removed => 'DELETED',
    _ => 'PUBLISHED',
  };

  String _dbReportStatus(ReportStatus s) => switch (s) {
    ReportStatus.reviewed => 'REVIEWED',
    ReportStatus.dismissed => 'DISMISSED',
    ReportStatus.actionTaken => 'ACTIONED',
    _ => 'OPEN',
  };

  String _dbRegStatus(EventRegistrationStatus s) => switch (s) {
    EventRegistrationStatus.waitlisted => 'WAITLIST',
    EventRegistrationStatus.cancelled => 'CANCELLED',
    EventRegistrationStatus.attended => 'ATTENDED',
    EventRegistrationStatus.noShow => 'NO_SHOW',
    _ => 'REGISTERED',
  };
}
