import 'workspace_models.dart';

enum WorkspaceMemberStatus {
  active,
  pending,
  invited,
  suspended,
  rejected,
  removed,
}

enum WorkspaceMemberSource {
  ownerCreation,
  codeJoin,
  invitation,
  manualEntry,
  bulkEntry,
}

enum JoinRequestStatus { pending, approved, rejected, cancelled }

enum InvitationIdentifierType { email, mobile, username }

enum InvitationStatus { pending, accepted, cancelled, expired }

T _enumOf<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final value in values) {
    if (value.name == raw) return value;
  }
  return fallback;
}

DateTime _dateOf(Object? raw, [DateTime? fallback]) =>
    DateTime.tryParse(raw as String? ?? '') ?? fallback ?? DateTime.now();

DateTime? _optionalDate(Object? raw) =>
    raw is String ? DateTime.tryParse(raw) : null;

String? _optionalText(Object? raw) {
  final value = (raw as String?)?.trim();
  return value == null || value.isEmpty ? null : value;
}

class WorkspaceMember {
  const WorkspaceMember({
    required this.id,
    required this.workspaceId,
    required this.userId,
    required this.displayName,
    required this.role,
    required this.status,
    required this.joinedAt,
    required this.source,
    this.username,
    this.mobile,
    this.email,
    this.avatarPath,
    this.invitedAt,
    this.approvedAt,
    this.approvedBy,
    this.membershipNumber,
  });

  final String id;
  final String workspaceId;
  final String userId;
  final String displayName;
  final String? username;
  final String? mobile;
  final String? email;
  final String? avatarPath;
  final WorkspaceRole role;
  final WorkspaceMemberStatus status;
  final DateTime joinedAt;
  final DateTime? invitedAt;
  final DateTime? approvedAt;
  final String? approvedBy;
  final WorkspaceMemberSource source;
  final String? membershipNumber;

  bool get isOwner => role == WorkspaceRole.owner;
  bool get isActive => status == WorkspaceMemberStatus.active;
  bool get canManage =>
      isActive && (role == WorkspaceRole.owner || role == WorkspaceRole.admin);

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'DM';
    return parts.take(2).map((part) => part[0].toUpperCase()).join();
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'userId': userId,
    'displayName': displayName,
    'username': username,
    'mobile': mobile,
    'email': email,
    'avatarPath': avatarPath,
    'role': role.name,
    'status': status.name,
    'joinedAt': joinedAt.toIso8601String(),
    'invitedAt': invitedAt?.toIso8601String(),
    'approvedAt': approvedAt?.toIso8601String(),
    'approvedBy': approvedBy,
    'source': source.name,
    'membershipNumber': membershipNumber,
  };

  factory WorkspaceMember.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final userId = json['userId'] as String? ?? '';
    if (id.isEmpty || workspaceId.isEmpty || userId.isEmpty) {
      throw const FormatException('Invalid member');
    }
    return WorkspaceMember(
      id: id,
      workspaceId: workspaceId,
      userId: userId,
      displayName: _optionalText(json['displayName']) ?? 'DigiMala User',
      username: _optionalText(json['username']),
      mobile: _optionalText(json['mobile']),
      email: _optionalText(json['email']),
      avatarPath: _optionalText(json['avatarPath']),
      role: _enumOf(WorkspaceRole.values, json['role'], WorkspaceRole.member),
      status: _enumOf(
        WorkspaceMemberStatus.values,
        json['status'],
        WorkspaceMemberStatus.active,
      ),
      joinedAt: _dateOf(json['joinedAt']),
      invitedAt: _optionalDate(json['invitedAt']),
      approvedAt: _optionalDate(json['approvedAt']),
      approvedBy: _optionalText(json['approvedBy']),
      source: _enumOf(
        WorkspaceMemberSource.values,
        json['source'],
        WorkspaceMemberSource.manualEntry,
      ),
      membershipNumber: _optionalText(json['membershipNumber']),
    );
  }

  WorkspaceMember copyWith({
    String? displayName,
    String? username,
    String? mobile,
    String? email,
    String? avatarPath,
    WorkspaceRole? role,
    WorkspaceMemberStatus? status,
    DateTime? joinedAt,
    DateTime? invitedAt,
    DateTime? approvedAt,
    String? approvedBy,
    WorkspaceMemberSource? source,
    String? membershipNumber,
  }) => WorkspaceMember(
    id: id,
    workspaceId: workspaceId,
    userId: userId,
    displayName: displayName ?? this.displayName,
    username: username ?? this.username,
    mobile: mobile ?? this.mobile,
    email: email ?? this.email,
    avatarPath: avatarPath ?? this.avatarPath,
    role: role ?? this.role,
    status: status ?? this.status,
    joinedAt: joinedAt ?? this.joinedAt,
    invitedAt: invitedAt ?? this.invitedAt,
    approvedAt: approvedAt ?? this.approvedAt,
    approvedBy: approvedBy ?? this.approvedBy,
    source: source ?? this.source,
    membershipNumber: membershipNumber ?? this.membershipNumber,
  );
}

class WorkspaceJoinRequest {
  const WorkspaceJoinRequest({
    required this.id,
    required this.workspaceId,
    required this.userId,
    required this.displayName,
    required this.requestedAt,
    required this.status,
    this.mobile,
    this.email,
    this.reviewedAt,
    this.reviewedBy,
    this.rejectionReason,
  });

  final String id;
  final String workspaceId;
  final String userId;
  final String displayName;
  final String? mobile;
  final String? email;
  final DateTime requestedAt;
  final JoinRequestStatus status;
  final DateTime? reviewedAt;
  final String? reviewedBy;
  final String? rejectionReason;

  bool get isPending => status == JoinRequestStatus.pending;

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'userId': userId,
    'displayName': displayName,
    'mobile': mobile,
    'email': email,
    'requestedAt': requestedAt.toIso8601String(),
    'status': status.name,
    'reviewedAt': reviewedAt?.toIso8601String(),
    'reviewedBy': reviewedBy,
    'rejectionReason': rejectionReason,
  };

  factory WorkspaceJoinRequest.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final userId = json['userId'] as String? ?? '';
    if (id.isEmpty || workspaceId.isEmpty || userId.isEmpty) {
      throw const FormatException('Invalid request');
    }
    return WorkspaceJoinRequest(
      id: id,
      workspaceId: workspaceId,
      userId: userId,
      displayName: _optionalText(json['displayName']) ?? 'DigiMala User',
      mobile: _optionalText(json['mobile']),
      email: _optionalText(json['email']),
      requestedAt: _dateOf(json['requestedAt']),
      status: _enumOf(
        JoinRequestStatus.values,
        json['status'],
        JoinRequestStatus.pending,
      ),
      reviewedAt: _optionalDate(json['reviewedAt']),
      reviewedBy: _optionalText(json['reviewedBy']),
      rejectionReason: _optionalText(json['rejectionReason']),
    );
  }

  WorkspaceJoinRequest copyWith({
    JoinRequestStatus? status,
    DateTime? reviewedAt,
    String? reviewedBy,
    String? rejectionReason,
  }) => WorkspaceJoinRequest(
    id: id,
    workspaceId: workspaceId,
    userId: userId,
    displayName: displayName,
    mobile: mobile,
    email: email,
    requestedAt: requestedAt,
    status: status ?? this.status,
    reviewedAt: reviewedAt ?? this.reviewedAt,
    reviewedBy: reviewedBy ?? this.reviewedBy,
    rejectionReason: rejectionReason ?? this.rejectionReason,
  );
}

class WorkspaceInvitation {
  const WorkspaceInvitation({
    required this.id,
    required this.workspaceId,
    required this.identifierType,
    required this.identifier,
    required this.role,
    required this.status,
    required this.createdAt,
    required this.createdBy,
    this.displayName,
    this.expiresAt,
    this.acceptedAt,
  });

  final String id;
  final String workspaceId;
  final InvitationIdentifierType identifierType;
  final String identifier;
  final String? displayName;
  final WorkspaceRole role;
  final InvitationStatus status;
  final DateTime createdAt;
  final DateTime? expiresAt;
  final String createdBy;
  final DateTime? acceptedAt;

  bool get isPending => status == InvitationStatus.pending;

  Map<String, Object?> toJson() => {
    'id': id,
    'workspaceId': workspaceId,
    'identifierType': identifierType.name,
    'identifier': identifier,
    'displayName': displayName,
    'role': role.name,
    'status': status.name,
    'createdAt': createdAt.toIso8601String(),
    'expiresAt': expiresAt?.toIso8601String(),
    'createdBy': createdBy,
    'acceptedAt': acceptedAt?.toIso8601String(),
  };

  factory WorkspaceInvitation.fromJson(Map<String, Object?> json) {
    final id = json['id'] as String? ?? '';
    final workspaceId = json['workspaceId'] as String? ?? '';
    final identifier = _optionalText(json['identifier']);
    if (id.isEmpty || workspaceId.isEmpty || identifier == null) {
      throw const FormatException('Invalid invitation');
    }
    return WorkspaceInvitation(
      id: id,
      workspaceId: workspaceId,
      identifierType: _enumOf(
        InvitationIdentifierType.values,
        json['identifierType'],
        InvitationIdentifierType.mobile,
      ),
      identifier: identifier,
      displayName: _optionalText(json['displayName']),
      role: _enumOf(WorkspaceRole.values, json['role'], WorkspaceRole.member),
      status: _enumOf(
        InvitationStatus.values,
        json['status'],
        InvitationStatus.pending,
      ),
      createdAt: _dateOf(json['createdAt']),
      expiresAt: _optionalDate(json['expiresAt']),
      createdBy: json['createdBy'] as String? ?? 'local-owner',
      acceptedAt: _optionalDate(json['acceptedAt']),
    );
  }

  WorkspaceInvitation copyWith({
    InvitationStatus? status,
    DateTime? acceptedAt,
    String? displayName,
    WorkspaceRole? role,
  }) => WorkspaceInvitation(
    id: id,
    workspaceId: workspaceId,
    identifierType: identifierType,
    identifier: identifier,
    displayName: displayName ?? this.displayName,
    role: role ?? this.role,
    status: status ?? this.status,
    createdAt: createdAt,
    expiresAt: expiresAt,
    createdBy: createdBy,
    acceptedAt: acceptedAt ?? this.acceptedAt,
  );
}

/// Identity of the signed-in user as seen by the membership layer.
class MemberIdentity {
  const MemberIdentity({
    required this.userId,
    required this.displayName,
    this.username,
    this.mobile,
    this.email,
  });

  final String userId;
  final String displayName;
  final String? username;
  final String? mobile;
  final String? email;

  /// Values an invitation may be addressed to for this user.
  Set<String> get identifiers => {
    if (mobile != null) normalizeIdentifier(mobile!),
    if (email != null) normalizeIdentifier(email!),
    if (username != null) normalizeIdentifier(username!),
  }..removeWhere((value) => value.isEmpty);
}

/// Comparable form of an invitation identifier: lower case, digits only for
/// mobiles so that country-code spacing does not create duplicates.
String normalizeIdentifier(String raw) {
  final trimmed = raw.trim().toLowerCase();
  if (trimmed.contains('@')) return trimmed;
  // Only phone-shaped values collapse to digits; usernames stay as typed.
  if (RegExp(r'^[+\d][\d\s()-]*$').hasMatch(trimmed)) {
    return trimmed.replaceAll(RegExp(r'\D'), '');
  }
  return trimmed;
}
