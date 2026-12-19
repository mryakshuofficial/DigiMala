import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/membership_models.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import '../services/workspace_permission_service.dart';
import 'widgets/add_member_sheet.dart';
import 'widgets/membership_widgets.dart';
import 'widgets/role_picker_sheet.dart';

class WorkspaceMembersScreen extends ConsumerWidget {
  const WorkspaceMembersScreen({required this.workspaceId, super.key});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.workspaceUnavailable)),
      );
    }
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    final membership = ref.watch(membershipControllerProvider);

    final members = membership.visibleMembersOf(workspaceId);
    final requests = membership.pendingRequestsOf(workspaceId);
    final invitations = membership.pendingInvitationsOf(workspaceId);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.membersTitle),
          actions: [
            if (access.canManageMembers)
              IconButton(
                tooltip: l10n.bulkAdd,
                icon: const Icon(Icons.playlist_add_rounded),
                onPressed: () =>
                    context.push('/workspaces/$workspaceId/members/bulk'),
              ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: '${l10n.membersTitle} ${members.length}'),
              Tab(text: '${l10n.requestsTitle} ${requests.length}'),
              Tab(text: '${l10n.invitedTitle} ${invitations.length}'),
            ],
          ),
        ),
        floatingActionButton: access.canManageMembers
            ? FloatingActionButton.extended(
                onPressed: () => showAddMemberSheet(
                  context: context,
                  workspaceId: workspaceId,
                  createdBy: access.userId ?? workspace.ownerId,
                ),
                icon: const Icon(Icons.person_add_alt_rounded),
                label: Text(l10n.addMember),
              )
            : null,
        body: SafeArea(
          child: TabBarView(
            children: [
              _MembersTab(workspaceId: workspaceId, members: members),
              _RequestsTab(
                workspaceId: workspaceId,
                requests: requests,
                access: access,
              ),
              _InvitesTab(
                invitations: invitations,
                canManage: access.canInviteMembers,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembersTab extends ConsumerWidget {
  const _MembersTab({required this.workspaceId, required this.members});

  final String workspaceId;
  final List<WorkspaceMember> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    if (members.isEmpty) return _EmptyTab(label: l10n.noMembers);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: members.length,
      itemBuilder: (context, index) {
        final member = members[index];
        return Card(
          child: ListTile(
            onTap: () => _showMemberDetail(context, workspaceId, member),
            leading: MemberAvatar(
              name: member.displayName,
              imagePath: member.avatarPath,
            ),
            title: Text(
              member.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Row(
              children: [
                StatusChip(label: memberRoleLabel(l10n, member.role)),
                const SizedBox(width: 6),
                StatusChip(
                  label: memberStatusLabel(l10n, member.status),
                  tone: toneForMemberStatus(member.status),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    shortDate(member.joinedAt),
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            trailing: _memberMenu(context, ref, access, member),
          ),
        );
      },
    );
  }

  Widget? _memberMenu(
    BuildContext context,
    WidgetRef ref,
    WorkspaceAccess access,
    WorkspaceMember member,
  ) {
    final l10n = context.l10n;
    // Owner is never editable through the normal member actions, and a peer
    // or lower-ranked manager may not act on an equal or higher role either.
    // The final say still lives in evaluateRoleAssignment/evaluateDiscipline;
    // this only decides whether the menu is worth showing.
    if (!access.canManageMembers || member.isOwner) return null;
    return PopupMenuButton<String>(
      onSelected: (value) => _handleAction(context, ref, access, member, value),
      itemBuilder: (menuContext) => [
        PopupMenuItem(value: 'view', child: Text(l10n.view)),
        if (access.canChangeRoles)
          PopupMenuItem(value: 'role', child: Text(l10n.changeRole)),
        PopupMenuItem(
          value: 'suspend',
          child: Text(
            member.status == WorkspaceMemberStatus.suspended
                ? l10n.reactivate
                : l10n.suspend,
          ),
        ),
        PopupMenuItem(value: 'remove', child: Text(l10n.remove)),
      ],
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    WorkspaceAccess access,
    WorkspaceMember member,
    String action,
  ) async {
    final controller = ref.read(membershipControllerProvider.notifier);
    switch (action) {
      case 'view':
        await _showMemberDetail(context, workspaceId, member);
      case 'role':
        await showRolePickerSheet(
          context,
          ref,
          workspaceId: workspaceId,
          member: member,
        );
      case 'suspend':
        if (member.status == WorkspaceMemberStatus.suspended) {
          final result = controller.reactivateMember(member.id, actor: access);
          if (result.isDenied && context.mounted) showNotAllowed(context);
          return;
        }
        if (await _confirm(context, context.l10n.suspendMemberQuestion)) {
          final result = controller.suspendMember(member.id, actor: access);
          if (result.isDenied && context.mounted) showNotAllowed(context);
        }
      case 'remove':
        if (await _confirm(
          context,
          context.l10n.removeMemberQuestion,
          destructive: true,
        )) {
          final result = controller.removeMember(member.id, actor: access);
          if (result.isDenied && context.mounted) showNotAllowed(context);
        }
    }
  }
}

Future<void> _showMemberDetail(
  BuildContext context,
  String workspaceId,
  WorkspaceMember member,
) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) =>
        _MemberDetailSheet(workspaceId: workspaceId, memberId: member.id),
  );
}

class _MemberDetailSheet extends ConsumerWidget {
  const _MemberDetailSheet({required this.workspaceId, required this.memberId});

  final String workspaceId;
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final member = ref.watch(membershipControllerProvider).memberById(memberId);
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    if (member == null) return const SizedBox.shrink();
    final canManage = access.canManageMembers && !member.isOwner;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              MemberAvatar(
                name: member.displayName,
                imagePath: member.avatarPath,
                radius: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.displayName,
                      style: Theme.of(context).textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusChip(label: memberRoleLabel(l10n, member.role)),
                        StatusChip(
                          label: memberStatusLabel(l10n, member.status),
                          tone: toneForMemberStatus(member.status),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _DetailRow(
            label: l10n.membershipNumber,
            value: member.membershipNumber ?? '-',
          ),
          _DetailRow(label: l10n.joined, value: shortDate(member.joinedAt)),
          if (member.mobile != null)
            _DetailRow(label: l10n.mobile, value: member.mobile!),
          if (member.email != null)
            _DetailRow(label: l10n.email, value: member.email!),
          if (member.username != null)
            _DetailRow(label: l10n.username, value: member.username!),
          _DetailRow(label: l10n.japCount, value: '0'),
          if (canManage) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (access.canChangeRoles)
                  OutlinedButton.icon(
                    // The sheet watches the provider, so the new role shows
                    // here as soon as the picker closes.
                    onPressed: () => showRolePickerSheet(
                      context,
                      ref,
                      workspaceId: workspaceId,
                      member: member,
                    ),
                    icon: const Icon(Icons.badge_outlined),
                    label: Text(l10n.changeRole),
                  ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final controller = ref.read(
                      membershipControllerProvider.notifier,
                    );
                    if (member.status == WorkspaceMemberStatus.suspended) {
                      final result = controller.reactivateMember(
                        member.id,
                        actor: access,
                      );
                      if (result.isDenied && context.mounted) {
                        showNotAllowed(context);
                      }
                      return;
                    }
                    if (await _confirm(context, l10n.suspendMemberQuestion)) {
                      final result = controller.suspendMember(
                        member.id,
                        actor: access,
                      );
                      if (result.isDenied && context.mounted) {
                        showNotAllowed(context);
                      }
                    }
                  },
                  icon: const Icon(Icons.pause_circle_outline_rounded),
                  label: Text(
                    member.status == WorkspaceMemberStatus.suspended
                        ? l10n.reactivate
                        : l10n.suspend,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final controller = ref.read(
                      membershipControllerProvider.notifier,
                    );
                    final navigator = Navigator.of(context);
                    if (await _confirm(
                      context,
                      l10n.removeMemberQuestion,
                      destructive: true,
                    )) {
                      final result = controller.removeMember(
                        member.id,
                        actor: access,
                      );
                      if (result.isDenied) {
                        if (context.mounted) showNotAllowed(context);
                      } else {
                        navigator.pop();
                      }
                    }
                  },
                  icon: const Icon(Icons.person_remove_alt_1_outlined),
                  label: Text(l10n.remove),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    ),
  );
}

class _RequestsTab extends ConsumerWidget {
  const _RequestsTab({
    required this.workspaceId,
    required this.requests,
    required this.access,
  });

  final String workspaceId;
  final List<WorkspaceJoinRequest> requests;
  final WorkspaceAccess access;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (requests.isEmpty) return _EmptyTab(label: l10n.noRequests);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    MemberAvatar(name: request.displayName, radius: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            request.displayName,
                            style: Theme.of(context).textTheme.titleSmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${l10n.requested} · ${shortDate(request.requestedAt)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (access.canApproveMembers)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => _reject(context, ref, request),
                        child: Text(l10n.reject),
                      ),
                      const SizedBox(width: 6),
                      FilledButton(
                        onPressed: () => ref
                            .read(membershipControllerProvider.notifier)
                            .approveRequest(
                              request.id,
                              reviewerId: access.userId ?? '',
                            ),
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

  Future<void> _reject(
    BuildContext context,
    WidgetRef ref,
    WorkspaceJoinRequest request,
  ) async {
    final l10n = context.l10n;
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.reject),
        content: TextField(
          controller: reasonController,
          maxLength: 120,
          maxLines: 2,
          decoration: InputDecoration(
            labelText: l10n.reason,
            border: const OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed ?? false) {
      ref
          .read(membershipControllerProvider.notifier)
          .rejectRequest(
            request.id,
            reviewerId: access.userId ?? '',
            reason: reasonController.text,
          );
    }
    reasonController.dispose();
  }
}

class _InvitesTab extends ConsumerWidget {
  const _InvitesTab({required this.invitations, required this.canManage});

  final List<WorkspaceInvitation> invitations;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (invitations.isEmpty) return _EmptyTab(label: l10n.noInvites);
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 96),
      itemCount: invitations.length,
      itemBuilder: (context, index) {
        final invitation = invitations[index];
        return Card(
          child: ListTile(
            leading: MemberAvatar(
              name: invitation.displayName ?? invitation.identifier,
              radius: 18,
            ),
            title: Text(
              invitation.displayName ?? invitation.identifier,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Row(
              children: [
                StatusChip(
                  label: invitationTypeLabel(l10n, invitation.identifierType),
                ),
                const SizedBox(width: 6),
                StatusChip(label: l10n.pending, tone: StatusTone.warning),
              ],
            ),
            trailing: canManage
                ? PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'resend') {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.inviteCreated)),
                        );
                        return;
                      }
                      ref
                          .read(membershipControllerProvider.notifier)
                          .cancelInvitation(invitation.id);
                    },
                    itemBuilder: (menuContext) => [
                      PopupMenuItem(value: 'resend', child: Text(l10n.resend)),
                      PopupMenuItem(
                        value: 'cancel',
                        child: Text(l10n.cancelInvite),
                      ),
                    ],
                  )
                : null,
          ),
        );
      },
    );
  }
}

class _EmptyTab extends StatelessWidget {
  const _EmptyTab({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.groups_outlined, size: 44),
        const SizedBox(height: 8),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );
}

Future<bool> _confirm(
  BuildContext context,
  String title, {
  bool destructive = false,
}) async {
  final l10n = context.l10n;
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(dialogContext).colorScheme.error,
                  foregroundColor: Theme.of(dialogContext).colorScheme.onError,
                )
              : null,
          child: Text(l10n.confirm),
        ),
      ],
    ),
  );
  return result ?? false;
}
