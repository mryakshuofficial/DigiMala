import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../domain/membership_models.dart';
import '../../providers/membership_controller.dart';
import '../../services/workspace_permission_service.dart';
import 'membership_widgets.dart';

/// Short, user-facing message for any denied action. The raw
/// [PermissionDenial] reason never reaches the UI — one calm phrase covers
/// every case so we never leak internal permission logic.
void showNotAllowed(BuildContext context) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(context.l10n.notAllowed)));
}

IconData _permissionIcon(WorkspacePermission permission) =>
    switch (permission) {
      WorkspacePermission.manageMembers => Icons.group_outlined,
      WorkspacePermission.manageCampaigns => Icons.campaign_outlined,
      WorkspacePermission.moderatePosts => Icons.shield_outlined,
      WorkspacePermission.createAnnouncements =>
        Icons.record_voice_over_outlined,
      WorkspacePermission.manageWorkspaceSettings => Icons.settings_outlined,
      _ => Icons.check_circle_outline_rounded,
    };

/// Compact role picker: current role, assignable roles with a short icon
/// preview of what each grants, and Save. Ownership never appears here.
Future<void> showRolePickerSheet(
  BuildContext context,
  WidgetRef ref, {
  required String workspaceId,
  required WorkspaceMember member,
}) async {
  final l10n = context.l10n;
  final actor = ref.read(workspaceAccessProvider(workspaceId));
  var selected = member.role;

  final confirmed = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.changeRole,
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${l10n.role}: ${memberRoleLabel(l10n, member.role)}',
                style: Theme.of(sheetContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              for (final role in assignableRoles)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(memberRoleLabel(l10n, role)),
                  subtitle: Wrap(
                    spacing: 4,
                    children: [
                      for (final permission in rolePreviewPermissions(role))
                        Icon(
                          _permissionIcon(permission),
                          size: 16,
                          color: Theme.of(sheetContext).colorScheme.outline,
                        ),
                    ],
                  ),
                  trailing: selected == role
                      ? const Icon(Icons.check_circle_rounded)
                      : const Icon(Icons.circle_outlined),
                  onTap: () => setSheetState(() => selected = role),
                ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(true),
                  child: Text(l10n.save),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (confirmed != true || !context.mounted) return;
  final result = ref
      .read(membershipControllerProvider.notifier)
      .changeRole(member.id, selected, actor: actor);
  if (result.isDenied && context.mounted) showNotAllowed(context);
}
