import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../auth/providers/auth_controller.dart';
import '../../notifications/domain/notification_models.dart';
import '../../notifications/providers/notification_controller.dart';
import '../data/workspace_invitation_repository.dart';
import '../data/workspace_join_repository.dart';
import '../data/workspace_membership_repository.dart';
import '../domain/membership_models.dart';
import '../domain/permission_models.dart';
import '../domain/workspace_models.dart';
import 'workspace_controller.dart';

final workspaceMembershipRepositoryProvider =
    Provider<WorkspaceMembershipRepository>((ref) {
      return WorkspaceMembershipRepository(
        ref.watch(sharedPreferencesProvider),
      );
    });

final workspaceJoinRepositoryProvider = Provider<WorkspaceJoinRepository>((
  ref,
) {
  return WorkspaceJoinRepository(ref.watch(sharedPreferencesProvider));
});

final workspaceInvitationRepositoryProvider =
    Provider<WorkspaceInvitationRepository>((ref) {
      return WorkspaceInvitationRepository(
        ref.watch(sharedPreferencesProvider),
      );
    });

/// The signed-in user as the membership layer sees them.
/// Guests have no identity and therefore cannot join a workspace.
final currentMemberIdentityProvider = Provider<MemberIdentity?>((ref) {
  final session = ref.watch(authControllerProvider).session;
  final user = session.user;
  if (!session.isAuthenticated || user == null) return null;
  final mobile = user.mobile.trim();
  final remoteId = user.id?.trim() ?? '';
  if (remoteId.isEmpty &&
      mobile.isEmpty &&
      (user.email?.trim().isEmpty ?? true)) {
    return null;
  }
  return MemberIdentity(
    userId: remoteId.isNotEmpty
        ? remoteId
        : mobile.isNotEmpty
        ? mobile
        : user.email!.trim(),
    displayName: user.fullName,
    mobile: mobile.isEmpty ? null : mobile,
    email: user.email,
  );
});

final membershipControllerProvider =
    NotifierProvider<MembershipController, MembershipState>(
      MembershipController.new,
    );

enum JoinCheck {
  notFound,
  joiningDisabled,
  alreadyMember,
  requestPending,
  blocked,
  inviteRequired,
  canJoin,
  canRequest,
}

class JoinLookup {
  const JoinLookup(this.check, {this.workspace, this.invitation});

  final JoinCheck check;
  final SpiritualWorkspace? workspace;
  final WorkspaceInvitation? invitation;
}

class BulkEntryAnalysis {
  const BulkEntryAnalysis({
    required this.valid,
    required this.invalidCount,
    required this.duplicateCount,
  });

  final List<String> valid;
  final int invalidCount;
  final int duplicateCount;

  int get validCount => valid.length;
  bool get hasImportable => valid.isNotEmpty;
}

/// Upper bound for one local bulk operation.
const int bulkEntryLimit = 100;

class MembershipController extends Notifier<MembershipState> {
  final _random = Random();
  var _busy = false;

  @override
  MembershipState build() {
    final workspaces = ref.read(workspaceControllerProvider).workspaces;
    ref.listen(workspaceControllerProvider, (previous, next) {
      _syncWithWorkspaces(next.workspaces);
    });
    final restored = MembershipState(
      members: ref.read(workspaceMembershipRepositoryProvider).loadAll(),
      requests: ref.read(workspaceJoinRepositoryProvider).loadAll(),
      invitations: ref.read(workspaceInvitationRepositoryProvider).loadAll(),
    );
    return _reconcile(restored, workspaces);
  }

  // ---------------------------------------------------------------- joining

  JoinLookup lookupByCode(String rawCode) {
    final code = rawCode.replaceAll(RegExp(r'\D'), '');
    final identity = ref.read(currentMemberIdentityProvider);
    if (code.length != 16 || identity == null) {
      return const JoinLookup(JoinCheck.notFound);
    }
    SpiritualWorkspace? workspace;
    for (final item in ref.read(workspaceControllerProvider).workspaces) {
      if (item.code == code && item.status != WorkspaceStatus.archived) {
        workspace = item;
        break;
      }
    }
    if (workspace == null) return const JoinLookup(JoinCheck.notFound);
    if (!workspace.allowCodeJoin) {
      return JoinLookup(JoinCheck.joiningDisabled, workspace: workspace);
    }

    final existing = state.memberOf(workspace.id, identity.userId);
    if (existing != null) {
      return switch (existing.status) {
        WorkspaceMemberStatus.active => JoinLookup(
          JoinCheck.alreadyMember,
          workspace: workspace,
        ),
        WorkspaceMemberStatus.suspended || WorkspaceMemberStatus.removed =>
          JoinLookup(JoinCheck.blocked, workspace: workspace),
        _ => _openLookup(workspace, identity),
      };
    }
    if (state.pendingRequestFor(workspace.id, identity.userId) != null) {
      return JoinLookup(JoinCheck.requestPending, workspace: workspace);
    }
    return _openLookup(workspace, identity);
  }

  JoinLookup _openLookup(
    SpiritualWorkspace workspace,
    MemberIdentity identity,
  ) {
    final invitation = state.pendingInvitationFor(workspace.id, identity);
    return switch (workspace.joiningMode) {
      WorkspaceJoiningMode.autoEntry => JoinLookup(
        JoinCheck.canJoin,
        workspace: workspace,
        invitation: invitation,
      ),
      WorkspaceJoiningMode.adminApproval => JoinLookup(
        invitation != null ? JoinCheck.canJoin : JoinCheck.canRequest,
        workspace: workspace,
        invitation: invitation,
      ),
      WorkspaceJoiningMode.inviteOnly => JoinLookup(
        invitation != null ? JoinCheck.canJoin : JoinCheck.inviteRequired,
        workspace: workspace,
        invitation: invitation,
      ),
    };
  }

  /// Adds the signed-in user as an active member. Returns null when the join
  /// is not allowed or already happened.
  WorkspaceMember? join(String workspaceId, {WorkspaceInvitation? invitation}) {
    final identity = ref.read(currentMemberIdentityProvider);
    final workspace = ref.read(workspaceControllerProvider).byId(workspaceId);
    if (_busy || identity == null || workspace == null) return null;
    _busy = true;
    try {
      final existing = state.memberOf(workspaceId, identity.userId);
      if (existing != null && existing.isActive) return null;
      final now = DateTime.now();
      final member = WorkspaceMember(
        id: existing?.id ?? _newId('member'),
        workspaceId: workspaceId,
        userId: identity.userId,
        displayName: identity.displayName,
        username: identity.username,
        mobile: identity.mobile,
        email: identity.email,
        role: WorkspaceRole.member,
        status: WorkspaceMemberStatus.active,
        joinedAt: now,
        invitedAt: invitation?.createdAt,
        approvedAt: now,
        source: invitation != null
            ? WorkspaceMemberSource.invitation
            : WorkspaceMemberSource.codeJoin,
        membershipNumber:
            existing?.membershipNumber ?? _nextMembershipNumber(workspaceId),
      );
      final members = [...state.members]
        ..removeWhere((item) => item.id == member.id)
        ..add(member);
      var invitations = state.invitations;
      if (invitation != null) {
        invitations = _replaceInvitation(
          invitation.copyWith(
            status: InvitationStatus.accepted,
            acceptedAt: now,
          ),
        );
      }
      _apply(members: members, invitations: invitations);
      return member;
    } finally {
      _busy = false;
    }
  }

  /// Creates a pending join request. Returns null when one already exists.
  WorkspaceJoinRequest? submitJoinRequest(String workspaceId) {
    final identity = ref.read(currentMemberIdentityProvider);
    if (_busy || identity == null) return null;
    if (state.pendingRequestFor(workspaceId, identity.userId) != null) {
      return null;
    }
    if (state.memberOf(workspaceId, identity.userId)?.isActive ?? false) {
      return null;
    }
    _busy = true;
    try {
      final request = WorkspaceJoinRequest(
        id: _newId('request'),
        workspaceId: workspaceId,
        userId: identity.userId,
        displayName: identity.displayName,
        mobile: identity.mobile,
        email: identity.email,
        requestedAt: DateTime.now(),
        status: JoinRequestStatus.pending,
      );
      _apply(requests: [...state.requests, request]);
      return request;
    } finally {
      _busy = false;
    }
  }

  void cancelJoinRequest(String requestId) {
    _updateRequest(
      requestId,
      (request) => request.copyWith(
        status: JoinRequestStatus.cancelled,
        reviewedAt: DateTime.now(),
      ),
    );
  }

  // -------------------------------------------------------------- reviewing

  void approveRequest(String requestId, {required String reviewerId}) {
    final request = state.requestById(requestId);
    if (request == null || !request.isPending) return;
    final now = DateTime.now();
    final existing = state.memberOf(request.workspaceId, request.userId);
    final member = WorkspaceMember(
      id: existing?.id ?? _newId('member'),
      workspaceId: request.workspaceId,
      userId: request.userId,
      displayName: request.displayName,
      mobile: request.mobile,
      email: request.email,
      role: existing?.role ?? WorkspaceRole.member,
      status: WorkspaceMemberStatus.active,
      joinedAt: existing?.joinedAt ?? now,
      approvedAt: now,
      approvedBy: reviewerId,
      source: WorkspaceMemberSource.codeJoin,
      membershipNumber:
          existing?.membershipNumber ??
          _nextMembershipNumber(request.workspaceId),
    );
    final members = [...state.members]
      ..removeWhere((item) => item.id == member.id)
      ..add(member);
    _apply(
      members: members,
      requests: _replaceRequest(
        request.copyWith(
          status: JoinRequestStatus.approved,
          reviewedAt: now,
          reviewedBy: reviewerId,
        ),
      ),
    );
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.joinDecision,
            entityId: requestId,
            payload: {'approve': true},
          ),
    );
    // The approved member is the one who should hear about this, not the
    // reviewer who just tapped Approve.
    if (request.userId == ref.read(currentMemberIdentityProvider)?.userId) {
      ref
          .read(notificationControllerProvider.notifier)
          .notify(
            category: NotificationCategory.joinApproval,
            title: request.displayName,
            workspaceId: request.workspaceId,
            route: '/workspaces/${request.workspaceId}',
          );
    }
  }

  void rejectRequest(
    String requestId, {
    required String reviewerId,
    String? reason,
  }) {
    final trimmed = reason?.trim();
    _updateRequest(
      requestId,
      (request) => request.copyWith(
        status: JoinRequestStatus.rejected,
        reviewedAt: DateTime.now(),
        reviewedBy: reviewerId,
        rejectionReason: trimmed == null || trimmed.isEmpty
            ? null
            : trimmed.substring(0, min(trimmed.length, 120)),
      ),
    );
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.joinDecision,
            entityId: requestId,
            payload: {'approve': false, 'reason': trimmed},
          ),
    );
  }

  // ------------------------------------------------------- member creation

  /// Owner-driven entry. When [activate] is false an invitation is recorded
  /// instead of an active member. Returns false when the entry is a duplicate.
  bool addMember({
    required String workspaceId,
    required InvitationIdentifierType type,
    required String identifier,
    required String createdBy,
    String? displayName,
    bool activate = true,
  }) {
    final value = identifier.trim();
    if (value.isEmpty || !isValidIdentifier(type, value)) return false;
    final key = normalizeIdentifier(value);
    if (state.hasIdentifier(workspaceId, key)) return false;
    final now = DateTime.now();
    final name = displayName?.trim();

    if (!activate) {
      final invite = WorkspaceInvitation(
        id: newUuid(),
        workspaceId: workspaceId,
        identifierType: type,
        identifier: value,
        displayName: name?.isEmpty ?? true ? null : name,
        role: WorkspaceRole.member,
        status: InvitationStatus.pending,
        createdAt: now,
        createdBy: createdBy,
      );
      _apply(invitations: [...state.invitations, invite]);
      unawaited(
        ref
            .read(syncControllerProvider.notifier)
            .enqueue(
              operationType: SyncOperationType.invitationCreate,
              entityId: invite.id,
              payload: invite.toJson(),
            ),
      );
      return true;
    }

    _apply(
      members: [
        ...state.members,
        WorkspaceMember(
          id: _newId('member'),
          workspaceId: workspaceId,
          userId: key,
          displayName: name == null || name.isEmpty ? value : name,
          username: type == InvitationIdentifierType.username ? value : null,
          mobile: type == InvitationIdentifierType.mobile ? value : null,
          email: type == InvitationIdentifierType.email ? value : null,
          role: WorkspaceRole.member,
          status: WorkspaceMemberStatus.active,
          joinedAt: now,
          approvedAt: now,
          approvedBy: createdBy,
          source: WorkspaceMemberSource.manualEntry,
          membershipNumber: _nextMembershipNumber(workspaceId),
        ),
      ],
    );
    return true;
  }

  /// Counts valid, invalid and duplicate lines without changing any data.
  BulkEntryAnalysis analyzeBulk({
    required String workspaceId,
    required InvitationIdentifierType type,
    required String rawInput,
  }) {
    final seen = <String>{};
    final valid = <String>[];
    var invalid = 0;
    var duplicates = 0;
    final lines = rawInput
        .split(RegExp(r'[\r\n,]+'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .take(bulkEntryLimit);
    for (final line in lines) {
      if (!isValidIdentifier(type, line)) {
        invalid++;
        continue;
      }
      final key = normalizeIdentifier(line);
      if (!seen.add(key) || state.hasIdentifier(workspaceId, key)) {
        duplicates++;
        continue;
      }
      valid.add(line);
    }
    return BulkEntryAnalysis(
      valid: valid,
      invalidCount: invalid,
      duplicateCount: duplicates,
    );
  }

  /// Imports pre-validated entries in one state update.
  int importBulk({
    required String workspaceId,
    required InvitationIdentifierType type,
    required List<String> entries,
    required String createdBy,
    required bool activate,
  }) {
    if (_busy || entries.isEmpty) return 0;
    _busy = true;
    try {
      final now = DateTime.now();
      final members = [...state.members];
      final invitations = [...state.invitations];
      final taken = <String>{};
      var imported = 0;
      var sequence = _nextMembershipSequence(workspaceId);
      for (final entry in entries.take(bulkEntryLimit)) {
        final key = normalizeIdentifier(entry);
        if (!taken.add(key) || state.hasIdentifier(workspaceId, key)) continue;
        if (activate) {
          members.add(
            WorkspaceMember(
              id: _newId('member'),
              workspaceId: workspaceId,
              userId: key,
              displayName: entry,
              username: type == InvitationIdentifierType.username
                  ? entry
                  : null,
              mobile: type == InvitationIdentifierType.mobile ? entry : null,
              email: type == InvitationIdentifierType.email ? entry : null,
              role: WorkspaceRole.member,
              status: WorkspaceMemberStatus.active,
              joinedAt: now,
              approvedAt: now,
              approvedBy: createdBy,
              source: WorkspaceMemberSource.bulkEntry,
              membershipNumber: _formatMembershipNumber(sequence++),
            ),
          );
        } else {
          invitations.add(
            WorkspaceInvitation(
              id: _newId('invite'),
              workspaceId: workspaceId,
              identifierType: type,
              identifier: entry,
              role: WorkspaceRole.member,
              status: InvitationStatus.pending,
              createdAt: now,
              createdBy: createdBy,
            ),
          );
        }
        imported++;
      }
      if (imported > 0) _apply(members: members, invitations: invitations);
      return imported;
    } finally {
      _busy = false;
    }
  }

  // ------------------------------------------------------ member management

  /// Every member mutation is re-checked here, not only in the UI, so a screen
  /// that forgets to hide a button still cannot perform the action.
  PermissionResult changeRole(
    String memberId,
    WorkspaceRole role, {
    required WorkspaceAccess actor,
  }) {
    final member = state.memberById(memberId);
    final decision = evaluateRoleAssignment(
      actor: actor,
      target: member,
      newRole: role,
    );
    if (decision.isDenied) return decision;
    _updateMember(memberId, (item) => item.copyWith(role: role));
    _enqueueMember(state.memberById(memberId));
    return decision;
  }

  PermissionResult suspendMember(
    String memberId, {
    required WorkspaceAccess actor,
  }) {
    final member = state.memberById(memberId);
    final decision = evaluateDiscipline(actor: actor, target: member);
    if (decision.isDenied) return decision;
    _updateMember(
      memberId,
      (item) => item.copyWith(status: WorkspaceMemberStatus.suspended),
    );
    _enqueueMember(state.memberById(memberId));
    _ensureSelectionValid();
    return decision;
  }

  PermissionResult reactivateMember(
    String memberId, {
    required WorkspaceAccess actor,
  }) {
    final member = state.memberById(memberId);
    final decision = evaluateDiscipline(actor: actor, target: member);
    if (decision.isDenied) return decision;
    _updateMember(
      memberId,
      (item) => item.copyWith(status: WorkspaceMemberStatus.active),
    );
    _enqueueMember(state.memberById(memberId));
    return decision;
  }

  /// History is preserved: the record is marked removed, not deleted.
  PermissionResult removeMember(
    String memberId, {
    required WorkspaceAccess actor,
  }) {
    final member = state.memberById(memberId);
    final decision = evaluateDiscipline(actor: actor, target: member);
    if (decision.isDenied) return decision;
    _updateMember(
      memberId,
      (item) => item.copyWith(status: WorkspaceMemberStatus.removed),
    );
    _enqueueMember(state.memberById(memberId));
    _ensureSelectionValid();
    return decision;
  }

  void mergeFromRemote({
    required List<WorkspaceMember> members,
    required List<WorkspaceJoinRequest> requests,
    required List<WorkspaceInvitation> invitations,
  }) {
    final memberMap = <String, WorkspaceMember>{
      for (final m in state.members) '${m.workspaceId}|${m.userId}': m,
    };
    for (final m in members) {
      memberMap['${m.workspaceId}|${m.userId}'] = m;
    }
    final requestMap = <String, WorkspaceJoinRequest>{
      for (final r in state.requests) deterministicUuid(r.id): r,
    };
    for (final r in requests) {
      requestMap[deterministicUuid(r.id)] = r;
    }
    final inviteMap = <String, WorkspaceInvitation>{
      for (final i in state.invitations) deterministicUuid(i.id): i,
    };
    for (final i in invitations) {
      inviteMap[deterministicUuid(i.id)] = i;
    }
    _apply(
      members: memberMap.values.toList(),
      requests: requestMap.values.toList(),
      invitations: inviteMap.values.toList(),
    );
  }

  void _enqueueMember(WorkspaceMember? member) {
    if (member == null || !isValidUuid(member.userId)) return;
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.memberMutation,
            entityId: member.id,
            payload: member.toJson(),
          ),
    );
  }

  /// Falls back to personal mode when the signed-in user loses access to the
  /// workspace that is currently selected.
  void _ensureSelectionValid() {
    final identity = ref.read(currentMemberIdentityProvider);
    final selected = ref.read(workspaceControllerProvider).selectedWorkspaceId;
    if (identity == null || selected == null) return;
    final member = state.memberOf(selected, identity.userId);
    if (member != null && !member.isActive) {
      ref.read(workspaceControllerProvider.notifier).selectWorkspace(null);
    }
  }

  void cancelInvitation(String invitationId) {
    final invitation = state.invitationById(invitationId);
    if (invitation == null || !invitation.isPending) return;
    _apply(
      invitations: _replaceInvitation(
        invitation.copyWith(status: InvitationStatus.cancelled),
      ),
    );
  }

  // ------------------------------------------------------------- internals

  void _syncWithWorkspaces(List<SpiritualWorkspace> workspaces) {
    final next = _reconcile(state, workspaces);
    if (!identical(next, state)) {
      state = next;
      _persist();
    }
  }

  /// Drops records of deleted workspaces and backfills owner memberships.
  MembershipState _reconcile(
    MembershipState current,
    List<SpiritualWorkspace> workspaces,
  ) {
    final known = {for (final item in workspaces) item.id};
    final members = current.members
        .where((item) => known.contains(item.workspaceId))
        .toList();
    final requests = current.requests
        .where((item) => known.contains(item.workspaceId))
        .toList();
    final invitations = current.invitations
        .where((item) => known.contains(item.workspaceId))
        .toList();

    var changed =
        members.length != current.members.length ||
        requests.length != current.requests.length ||
        invitations.length != current.invitations.length;

    for (final workspace in workspaces) {
      final owner = members.firstWhereOrNull(
        (item) =>
            item.workspaceId == workspace.id &&
            item.userId == workspace.ownerId,
      );
      if (owner != null) continue;
      members.add(
        WorkspaceMember(
          id: 'member_owner_${workspace.id}',
          workspaceId: workspace.id,
          userId: workspace.ownerId,
          displayName: workspace.ownerName,
          mobile: workspace.contactMobile,
          role: WorkspaceRole.owner,
          status: WorkspaceMemberStatus.active,
          joinedAt: workspace.createdAt,
          approvedAt: workspace.createdAt,
          source: WorkspaceMemberSource.ownerCreation,
          membershipNumber: _formatMembershipNumber(1),
        ),
      );
      changed = true;
    }
    if (!changed) return current;
    return MembershipState(
      members: members,
      requests: requests,
      invitations: invitations,
    );
  }

  void _updateMember(
    String memberId,
    WorkspaceMember Function(WorkspaceMember member) transform,
  ) {
    final members = [...state.members];
    final index = members.indexWhere((item) => item.id == memberId);
    if (index == -1) return;
    members[index] = transform(members[index]);
    _apply(members: members);
  }

  void _updateRequest(
    String requestId,
    WorkspaceJoinRequest Function(WorkspaceJoinRequest request) transform,
  ) {
    final request = state.requestById(requestId);
    if (request == null || !request.isPending) return;
    _apply(requests: _replaceRequest(transform(request)));
  }

  List<WorkspaceJoinRequest> _replaceRequest(WorkspaceJoinRequest request) {
    return [
      for (final item in state.requests)
        if (item.id == request.id) request else item,
    ];
  }

  List<WorkspaceInvitation> _replaceInvitation(WorkspaceInvitation invitation) {
    return [
      for (final item in state.invitations)
        if (item.id == invitation.id) invitation else item,
    ];
  }

  void _apply({
    List<WorkspaceMember>? members,
    List<WorkspaceJoinRequest>? requests,
    List<WorkspaceInvitation>? invitations,
  }) {
    state = MembershipState(
      members: members ?? state.members,
      requests: requests ?? state.requests,
      invitations: invitations ?? state.invitations,
    );
    _persist();
  }

  void _persist() {
    ref.read(workspaceMembershipRepositoryProvider).saveAll(state.members);
    ref.read(workspaceJoinRepositoryProvider).saveAll(state.requests);
    ref.read(workspaceInvitationRepositoryProvider).saveAll(state.invitations);
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(100000)}';

  int _nextMembershipSequence(String workspaceId) {
    var highest = 0;
    for (final member in state.members) {
      if (member.workspaceId != workspaceId) continue;
      final number = member.membershipNumber;
      if (number == null || !number.startsWith('DM-')) continue;
      final parsed = int.tryParse(number.substring(3));
      if (parsed != null && parsed > highest) highest = parsed;
    }
    return highest + 1;
  }

  String _nextMembershipNumber(String workspaceId) =>
      _formatMembershipNumber(_nextMembershipSequence(workspaceId));

  String _formatMembershipNumber(int sequence) =>
      'DM-${sequence.toString().padLeft(6, '0')}';
}

bool isValidIdentifier(InvitationIdentifierType type, String value) {
  final trimmed = value.trim();
  return switch (type) {
    InvitationIdentifierType.email => RegExp(
      r'^[\w.+-]+@[\w-]+\.[\w.-]+$',
    ).hasMatch(trimmed),
    InvitationIdentifierType.mobile =>
      RegExp(r'^[+\d][\d\s()-]*$').hasMatch(trimmed) &&
          trimmed.replaceAll(RegExp(r'\D'), '').length >= 6 &&
          trimmed.replaceAll(RegExp(r'\D'), '').length <= 15,
    InvitationIdentifierType.username => RegExp(
      r'^[a-zA-Z0-9._-]{3,30}$',
    ).hasMatch(trimmed),
  };
}

class MembershipState {
  const MembershipState({
    required this.members,
    required this.requests,
    required this.invitations,
  });

  final List<WorkspaceMember> members;
  final List<WorkspaceJoinRequest> requests;
  final List<WorkspaceInvitation> invitations;

  List<WorkspaceMember> activeMembersOf(String workspaceId) => [
    for (final item in members)
      if (item.workspaceId == workspaceId && item.isActive) item,
  ]..sort(_byRoleThenName);

  List<WorkspaceMember> visibleMembersOf(String workspaceId) => [
    for (final item in members)
      if (item.workspaceId == workspaceId &&
          item.status != WorkspaceMemberStatus.removed)
        item,
  ]..sort(_byRoleThenName);

  List<WorkspaceJoinRequest> pendingRequestsOf(String workspaceId) => [
    for (final item in requests)
      if (item.workspaceId == workspaceId && item.isPending) item,
  ]..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

  List<WorkspaceInvitation> pendingInvitationsOf(String workspaceId) => [
    for (final item in invitations)
      if (item.workspaceId == workspaceId && item.isPending) item,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<WorkspaceJoinRequest> pendingRequestsOfUser(String userId) => [
    for (final item in requests)
      if (item.userId == userId && item.isPending) item,
  ]..sort((a, b) => b.requestedAt.compareTo(a.requestedAt));

  List<WorkspaceInvitation> pendingInvitationsFor(MemberIdentity identity) {
    final keys = identity.identifiers;
    return [
      for (final item in invitations)
        if (item.isPending &&
            keys.contains(normalizeIdentifier(item.identifier)))
          item,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  WorkspaceInvitation? pendingInvitationFor(
    String workspaceId,
    MemberIdentity identity,
  ) {
    final keys = identity.identifiers;
    return invitations.firstWhereOrNull(
      (item) =>
          item.workspaceId == workspaceId &&
          item.isPending &&
          keys.contains(normalizeIdentifier(item.identifier)),
    );
  }

  int activeMemberCount(String workspaceId) => members
      .where((item) => item.workspaceId == workspaceId && item.isActive)
      .length;

  WorkspaceMember? memberOf(String workspaceId, String userId) =>
      members.firstWhereOrNull(
        (item) => item.workspaceId == workspaceId && item.userId == userId,
      );

  WorkspaceMember? memberById(String id) =>
      members.firstWhereOrNull((item) => item.id == id);

  WorkspaceJoinRequest? requestById(String id) =>
      requests.firstWhereOrNull((item) => item.id == id);

  WorkspaceInvitation? invitationById(String id) =>
      invitations.firstWhereOrNull((item) => item.id == id);

  WorkspaceJoinRequest? pendingRequestFor(String workspaceId, String userId) =>
      requests.firstWhereOrNull(
        (item) =>
            item.workspaceId == workspaceId &&
            item.userId == userId &&
            item.isPending,
      );

  /// True when the identifier is already a member or an open invitation.
  bool hasIdentifier(String workspaceId, String normalized) {
    for (final member in members) {
      if (member.workspaceId != workspaceId) continue;
      if (member.status == WorkspaceMemberStatus.removed) continue;
      if (normalizeIdentifier(member.userId) == normalized) return true;
      for (final value in [member.mobile, member.email, member.username]) {
        if (value != null && normalizeIdentifier(value) == normalized) {
          return true;
        }
      }
    }
    for (final invitation in invitations) {
      if (invitation.workspaceId == workspaceId &&
          invitation.isPending &&
          normalizeIdentifier(invitation.identifier) == normalized) {
        return true;
      }
    }
    return false;
  }

  /// Role of [userId] inside the workspace, or null when not an active member.
  WorkspaceRole? roleOf(String workspaceId, String? userId) {
    if (userId == null) return null;
    final member = memberOf(workspaceId, userId);
    return member != null && member.isActive ? member.role : null;
  }

  static int _byRoleThenName(WorkspaceMember a, WorkspaceMember b) {
    final byRole = a.role.index.compareTo(b.role.index);
    if (byRole != 0) return byRole;
    return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
  }
}

extension _FirstWhereOrNull<T> on List<T> {
  T? firstWhereOrNull(bool Function(T element) test) {
    for (final element in this) {
      if (test(element)) return element;
    }
    return null;
  }
}
