import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/membership_models.dart';
import '../domain/permission_models.dart';
import '../domain/workspace_models.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';

// Every permission type (WorkspacePermission, PermissionResult,
// WorkspaceAccess, evaluateRoleAssignment, evaluateDiscipline, ...) is
// available to anything that imports this service — screens should not need
// a second import to use the permission model.
export '../domain/permission_models.dart';

/// Resolves what the signed-in member may do inside one workspace.
///
/// IMPORTANT: these checks are convenience and UX only. They run entirely on
/// the device, so a determined user could bypass them. They are NOT production
/// security. Once a backend exists every mutation must be authorised again on
/// the server, and this service becomes a mirror of the server's rules rather
/// than the rules themselves.
class WorkspacePermissionService {
  const WorkspacePermissionService();

  /// Permissions granted by a member's role, or an empty set when the member
  /// is not active (guest, pending, suspended or removed).
  Set<WorkspacePermission> permissionsFor({
    required SpiritualWorkspace? workspace,
    required WorkspaceMember? member,
    required String? userId,
  }) {
    if (workspace == null || userId == null) return const {};
    if (member == null) {
      // A workspace created before memberships existed still belongs to the
      // account that created it.
      return workspace.ownerId == userId
          ? defaultRolePermissions[WorkspaceRole.owner]!
          : const {};
    }
    if (!member.isActive) return const {};
    return defaultRolePermissions[member.role] ?? const {};
  }

  WorkspaceAccess accessFor({
    required SpiritualWorkspace? workspace,
    required WorkspaceMember? member,
    required String? userId,
  }) {
    final permissions = permissionsFor(
      workspace: workspace,
      member: member,
      userId: userId,
    );
    if (permissions.isEmpty) return const WorkspaceAccess.none();
    return WorkspaceAccess(
      workspaceId: workspace!.id,
      userId: userId,
      role: member != null
          ? member.role
          : (workspace.ownerId == userId ? WorkspaceRole.owner : null),
      permissions: permissions,
    );
  }
}

const workspacePermissionService = WorkspacePermissionService();

/// Access for the signed-in user in a given workspace. Screens ask this
/// instead of comparing role names.
final workspaceAccessProvider = Provider.family<WorkspaceAccess, String>((
  ref,
  workspaceId,
) {
  final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
  final identity = ref.watch(currentMemberIdentityProvider);
  final membership = ref.watch(membershipControllerProvider);
  final userId = identity?.userId;
  return workspacePermissionService.accessFor(
    workspace: workspace,
    member: userId == null ? null : membership.memberOf(workspaceId, userId),
    userId: userId,
  );
});
