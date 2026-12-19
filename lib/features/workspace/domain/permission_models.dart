import 'membership_models.dart';
import 'workspace_models.dart';

/// Every distinct thing a member may be allowed to do inside a workspace.
///
/// New capabilities are added here and granted in [defaultRolePermissions];
/// screens must never test a role name directly.
enum WorkspacePermission {
  viewWorkspace,
  editWorkspace,
  manageMembers,
  approveMembers,
  inviteMembers,
  removeMembers,
  changeMemberRoles,
  manageCampaigns,
  approveContributions,
  createAnnouncements,
  createPosts,
  moderatePosts,
  moderateComments,
  manageEvents,
  manageLibrary,
  viewWorkspaceReports,
  manageWorkspaceSettings,
}

/// Capabilities that belong to the workspace owner alone. An admin never
/// receives these, and no role picker can hand them out.
const ownerOnlyPermissions = <WorkspacePermission>{
  WorkspacePermission.editWorkspace,
  WorkspacePermission.manageWorkspaceSettings,
};

const _memberPermissions = <WorkspacePermission>{
  WorkspacePermission.viewWorkspace,
  WorkspacePermission.createPosts,
};

const _moderatorPermissions = <WorkspacePermission>{
  ..._memberPermissions,
  WorkspacePermission.createAnnouncements,
  WorkspacePermission.moderatePosts,
  WorkspacePermission.moderateComments,
  WorkspacePermission.viewWorkspaceReports,
};

const _adminPermissions = <WorkspacePermission>{
  ..._moderatorPermissions,
  WorkspacePermission.manageMembers,
  WorkspacePermission.approveMembers,
  WorkspacePermission.inviteMembers,
  WorkspacePermission.removeMembers,
  WorkspacePermission.changeMemberRoles,
  WorkspacePermission.manageCampaigns,
  WorkspacePermission.approveContributions,
  WorkspacePermission.manageEvents,
  WorkspacePermission.manageLibrary,
};

const _ownerPermissions = <WorkspacePermission>{
  ..._adminPermissions,
  ...ownerOnlyPermissions,
};

/// Default grant for each role. Per-workspace customisation can be layered on
/// top of this map later without touching any screen.
const defaultRolePermissions = <WorkspaceRole, Set<WorkspacePermission>>{
  WorkspaceRole.owner: _ownerPermissions,
  WorkspaceRole.admin: _adminPermissions,
  WorkspaceRole.moderator: _moderatorPermissions,
  WorkspaceRole.member: _memberPermissions,
};

/// Roles that a role picker may hand out. Ownership is deliberately absent:
/// the creator stays owner and ownership transfer is a separate future flow.
const assignableRoles = <WorkspaceRole>[
  WorkspaceRole.admin,
  WorkspaceRole.moderator,
  WorkspaceRole.member,
];

/// Ordering used when comparing authority. Lower index means more authority.
int roleRank(WorkspaceRole role) => switch (role) {
  WorkspaceRole.owner => 0,
  WorkspaceRole.admin => 1,
  WorkspaceRole.moderator => 2,
  WorkspaceRole.member => 3,
};

/// A short, icon-friendly summary of what a role can do, for the role picker.
List<WorkspacePermission> rolePreviewPermissions(WorkspaceRole role) => [
  for (final permission in const [
    WorkspacePermission.manageMembers,
    WorkspacePermission.manageCampaigns,
    WorkspacePermission.moderatePosts,
    WorkspacePermission.createAnnouncements,
    WorkspacePermission.manageWorkspaceSettings,
  ])
    if (defaultRolePermissions[role]?.contains(permission) ?? false) permission,
];

/// Why an action was refused. The UI turns this into one short line; the raw
/// value never reaches the user.
enum PermissionDenial {
  notAMember,
  suspended,
  insufficientRole,
  ownerProtected,
  selfPromotion,
  disabled,
}

/// Result of a permission question. Kept as a value so controllers can refuse
/// an action and the UI can show one friendly message.
class PermissionResult {
  const PermissionResult.allowed() : denial = null;
  const PermissionResult.denied(this.denial);

  final PermissionDenial? denial;

  bool get isAllowed => denial == null;
  bool get isDenied => denial != null;
}

/// Everything a screen or controller needs to decide what one member may do
/// in one workspace.
class WorkspaceAccess {
  const WorkspaceAccess({
    required this.workspaceId,
    required this.userId,
    required this.role,
    required this.permissions,
  });

  const WorkspaceAccess.none()
    : workspaceId = '',
      userId = null,
      role = null,
      permissions = const {};

  final String workspaceId;
  final String? userId;
  final WorkspaceRole? role;
  final Set<WorkspacePermission> permissions;

  bool can(WorkspacePermission permission) => permissions.contains(permission);

  bool get isActiveMember => permissions.isNotEmpty;
  bool get isOwner => role == WorkspaceRole.owner;
  bool get canManageMembers => can(WorkspacePermission.manageMembers);
  bool get canApproveMembers => can(WorkspacePermission.approveMembers);
  bool get canInviteMembers => can(WorkspacePermission.inviteMembers);
  bool get canChangeRoles => can(WorkspacePermission.changeMemberRoles);
  bool get canManageCampaigns => can(WorkspacePermission.manageCampaigns);
  bool get canApproveContributions =>
      can(WorkspacePermission.approveContributions);
  bool get canManageSettings =>
      can(WorkspacePermission.manageWorkspaceSettings);
  bool get canEditWorkspace => can(WorkspacePermission.editWorkspace);
  bool get canCreatePosts => can(WorkspacePermission.createPosts);
  bool get canCreateAnnouncements =>
      can(WorkspacePermission.createAnnouncements);
  bool get canModerateCommunity =>
      can(WorkspacePermission.moderatePosts) ||
      can(WorkspacePermission.moderateComments);
  bool get canViewReports => can(WorkspacePermission.viewWorkspaceReports);
}

/// Whether [actor] may set [target]'s role to [newRole].
///
/// Kept as a pure function so controllers can enforce it without depending on
/// any provider, and so the same rules can be reused by a future backend.
PermissionResult evaluateRoleAssignment({
  required WorkspaceAccess actor,
  required WorkspaceMember? target,
  required WorkspaceRole newRole,
}) {
  if (target == null) {
    return const PermissionResult.denied(PermissionDenial.notAMember);
  }
  if (!actor.canChangeRoles) {
    return const PermissionResult.denied(PermissionDenial.insufficientRole);
  }
  // Ownership is never handed out or removed through the role picker.
  if (target.isOwner || newRole == WorkspaceRole.owner) {
    return const PermissionResult.denied(PermissionDenial.ownerProtected);
  }
  // Nobody promotes themselves.
  if (target.userId == actor.userId) {
    return const PermissionResult.denied(PermissionDenial.selfPromotion);
  }
  // Only a member in good standing can hold a role.
  if (!target.isActive) {
    return const PermissionResult.denied(PermissionDenial.suspended);
  }
  // An admin may not act on a peer; only the owner outranks an admin.
  if (!actor.isOwner &&
      roleRank(target.role) <= roleRank(actor.role ?? WorkspaceRole.member)) {
    return const PermissionResult.denied(PermissionDenial.insufficientRole);
  }
  return const PermissionResult.allowed();
}

/// Whether [actor] may suspend, reactivate or remove [target].
PermissionResult evaluateDiscipline({
  required WorkspaceAccess actor,
  required WorkspaceMember? target,
}) {
  if (target == null) {
    return const PermissionResult.denied(PermissionDenial.notAMember);
  }
  if (!actor.can(WorkspacePermission.removeMembers)) {
    return const PermissionResult.denied(PermissionDenial.insufficientRole);
  }
  if (target.isOwner) {
    return const PermissionResult.denied(PermissionDenial.ownerProtected);
  }
  if (target.userId == actor.userId) {
    return const PermissionResult.denied(PermissionDenial.selfPromotion);
  }
  if (!actor.isOwner &&
      roleRank(target.role) <= roleRank(actor.role ?? WorkspaceRole.member)) {
    return const PermissionResult.denied(PermissionDenial.insufficientRole);
  }
  return const PermissionResult.allowed();
}
