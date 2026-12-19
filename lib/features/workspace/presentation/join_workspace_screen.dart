import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/sync/supabase_sync_service.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../domain/membership_models.dart';
import '../domain/workspace_models.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import 'widgets/membership_widgets.dart';
import 'widgets/workspace_code_field.dart';

class JoinWorkspaceScreen extends ConsumerStatefulWidget {
  const JoinWorkspaceScreen({super.key});

  @override
  ConsumerState<JoinWorkspaceScreen> createState() =>
      _JoinWorkspaceScreenState();
}

class _JoinWorkspaceScreenState extends ConsumerState<JoinWorkspaceScreen> {
  final _codeController = TextEditingController();
  final _codeFocus = FocusNode();
  String? _errorText;
  var _submitting = false;

  @override
  void initState() {
    super.initState();
    _codeController.addListener(_onCodeChanged);
  }

  @override
  void dispose() {
    _codeController
      ..removeListener(_onCodeChanged)
      ..dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  void _onCodeChanged() => setState(() => _errorText = null);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final identity = ref.watch(currentMemberIdentityProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.joinWorkspaceTitle)),
      body: SafeArea(
        child: identity == null
            ? _LoginRequiredView(l10n: l10n)
            : _JoinBody(
                l10n: l10n,
                identity: identity,
                codeController: _codeController,
                codeFocus: _codeFocus,
                errorText: _errorText,
                submitting: _submitting,
                onJoinPressed: _handleJoin,
                onScanPressed: _showScanPlaceholder,
              ),
      ),
    );
  }

  Future<void> _handleJoin() async {
    if (_submitting || !isCompleteWorkspaceCode(_codeController.text)) return;
    final l10n = context.l10n;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    final controller = ref.read(membershipControllerProvider.notifier);
    var lookup = controller.lookupByCode(_codeController.text);
    if (lookup.check == JoinCheck.notFound &&
        ref.read(backendEnvironmentProvider).canUseSupabase) {
      final remote = await ref
          .read(supabaseSyncServiceProvider)
          .lookupWorkspaceByCode(_codeController.text);
      if (remote != null && remote.found && remote.workspace != null) {
        final ws = remote.workspace!;
        final check = switch (remote.existingMemberStatus?.toUpperCase()) {
          'ACTIVE' => JoinCheck.alreadyMember,
          'SUSPENDED' || 'REMOVED' => JoinCheck.blocked,
          _ =>
            remote.pendingRequest
                ? JoinCheck.requestPending
                : switch (ws.joiningMode) {
                    WorkspaceJoiningMode.autoEntry => JoinCheck.canJoin,
                    WorkspaceJoiningMode.adminApproval => JoinCheck.canRequest,
                    WorkspaceJoiningMode.inviteOnly => JoinCheck.inviteRequired,
                  },
        };
        lookup = JoinLookup(
          ws.allowCodeJoin ? check : JoinCheck.joiningDisabled,
          workspace: ws,
        );
      }
    }
    if (!mounted) return;
    setState(() => _submitting = false);

    switch (lookup.check) {
      case JoinCheck.notFound:
        setState(() => _errorText = l10n.workspaceNotFound);
      case JoinCheck.joiningDisabled:
      case JoinCheck.blocked:
        setState(() => _errorText = l10n.joiningClosed);
      case JoinCheck.alreadyMember:
        setState(() => _errorText = l10n.alreadyJoined);
      case JoinCheck.requestPending:
        setState(() => _errorText = l10n.requestSent);
      case JoinCheck.canJoin:
      case JoinCheck.canRequest:
      case JoinCheck.inviteRequired:
        await _showPreview(lookup);
    }
  }

  Future<void> _showPreview(JoinLookup lookup) async {
    final workspace = lookup.workspace;
    if (workspace == null) return;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) =>
          _JoinPreviewSheet(workspace: workspace, check: lookup.check),
    );
    if (!mounted || confirmed != true) return;

    if (ref.read(backendEnvironmentProvider).canUseSupabase) {
      final remoteOutcome = await ref
          .read(supabaseSyncServiceProvider)
          .joinWorkspaceByCode(_codeController.text);
      if (!mounted) return;
      if (remoteOutcome != null) {
        if (remoteOutcome.outcome == 'requested' ||
            remoteOutcome.outcome == 'request_pending') {
          _codeController.clear();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(context.l10n.requestSent)));
          return;
        }
        if (remoteOutcome.outcome == 'joined' ||
            remoteOutcome.outcome == 'already_member') {
          final id = remoteOutcome.workspaceId ?? workspace.id;
          ref.read(workspaceControllerProvider.notifier).selectWorkspace(id);
          _codeController.clear();
          context.push('/workspaces/$id');
          return;
        }
        if (remoteOutcome.outcome == 'blocked' ||
            remoteOutcome.outcome == 'joining_disabled' ||
            remoteOutcome.outcome == 'invite_required') {
          setState(() => _errorText = context.l10n.joiningClosed);
          return;
        }
      }
    }

    final controller = ref.read(membershipControllerProvider.notifier);
    if (lookup.check == JoinCheck.canRequest) {
      final request = controller.submitJoinRequest(workspace.id);
      if (request == null) return;
      _codeController.clear();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.requestSent)));
      return;
    }

    final member = controller.join(workspace.id, invitation: lookup.invitation);
    if (member == null) return;
    ref
        .read(workspaceControllerProvider.notifier)
        .selectWorkspace(workspace.id);
    _codeController.clear();
    if (mounted) context.push('/workspaces/${workspace.id}');
  }

  Future<void> _showScanPlaceholder() async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.qr_code_scanner_rounded, size: 44),
            const SizedBox(height: 10),
            Text(l10n.qrScan, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              l10n.qrScanSoon,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(sheetContext).pop(),
                icon: const Icon(Icons.keyboard_alt_outlined),
                label: Text(l10n.enterManually),
              ),
            ),
          ],
        ),
      ),
    );
    if (mounted) _codeFocus.requestFocus();
  }
}

class _JoinBody extends ConsumerWidget {
  const _JoinBody({
    required this.l10n,
    required this.identity,
    required this.codeController,
    required this.codeFocus,
    required this.errorText,
    required this.submitting,
    required this.onJoinPressed,
    required this.onScanPressed,
  });

  final AppLocalizations l10n;
  final MemberIdentity identity;
  final TextEditingController codeController;
  final FocusNode codeFocus;
  final String? errorText;
  final bool submitting;
  final Future<void> Function() onJoinPressed;
  final Future<void> Function() onScanPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membership = ref.watch(membershipControllerProvider);
    final workspaces = ref.watch(workspaceControllerProvider);
    final invitations = membership.pendingInvitationsFor(identity);
    final pendingRequests = membership.pendingRequestsOfUser(identity.userId);
    final joined =
        membership.members
            .where((item) => item.userId == identity.userId && item.isActive)
            .toList()
          ..sort((a, b) => b.joinedAt.compareTo(a.joinedAt));
    final ready = isCompleteWorkspaceCode(codeController.text) && !submitting;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        WorkspaceCodeField(
          controller: codeController,
          focusNode: codeFocus,
          labelText: l10n.enterCode,
          errorText: errorText,
          onSubmitted: onJoinPressed,
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: ready ? onJoinPressed : null,
            icon: const Icon(Icons.group_add_rounded),
            label: Text(l10n.join),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onScanPressed,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: Text(l10n.qrScan),
        ),
        if (invitations.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionLabel(l10n.invitations),
          for (final invitation in invitations)
            _InvitationTile(
              invitation: invitation,
              workspace: workspaces.byId(invitation.workspaceId),
            ),
        ],
        if (pendingRequests.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionLabel(l10n.pending),
          for (final request in pendingRequests)
            _PendingRequestTile(
              request: request,
              workspace: workspaces.byId(request.workspaceId),
            ),
        ],
        if (joined.isNotEmpty) ...[
          const SizedBox(height: 20),
          _SectionLabel(l10n.recentlyJoined),
          Card(
            child: ListTile(
              leading: MemberAvatar(
                name:
                    workspaces.byId(joined.first.workspaceId)?.name ??
                    l10n.workspace,
                imagePath: workspaces.byId(joined.first.workspaceId)?.logoPath,
              ),
              title: Text(
                workspaces.byId(joined.first.workspaceId)?.name ??
                    l10n.workspaceUnavailable,
              ),
              subtitle: Text(
                '${l10n.joined} · ${shortDate(joined.first.joinedAt)}',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () {
                ref
                    .read(workspaceControllerProvider.notifier)
                    .selectWorkspace(joined.first.workspaceId);
                context.push('/workspaces/${joined.first.workspaceId}');
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _JoinPreviewSheet extends ConsumerWidget {
  const _JoinPreviewSheet({required this.workspace, required this.check});

  final SpiritualWorkspace workspace;
  final JoinCheck check;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final memberCount = ref
        .watch(membershipControllerProvider)
        .activeMemberCount(workspace.id);
    final blocked = check == JoinCheck.inviteRequired;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WorkspaceJoinPreview(workspace: workspace, memberCount: memberCount),
          const SizedBox(height: 18),
          if (blocked)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 18),
                const SizedBox(width: 6),
                Text(l10n.inviteRequired),
              ],
            )
          else
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(true),
                icon: Icon(
                  check == JoinCheck.canRequest
                      ? Icons.send_rounded
                      : Icons.group_add_rounded,
                ),
                label: Text(
                  check == JoinCheck.canRequest ? l10n.requestJoin : l10n.join,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _InvitationTile extends ConsumerWidget {
  const _InvitationTile({required this.invitation, required this.workspace});

  final WorkspaceInvitation invitation;
  final SpiritualWorkspace? workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final target = workspace;
    return Card(
      child: ListTile(
        leading: MemberAvatar(
          name: target?.name ?? 'DM',
          imagePath: target?.logoPath,
        ),
        title: Text(target?.name ?? l10n.workspaceUnavailable),
        subtitle: Text(shortDate(invitation.createdAt)),
        trailing: target == null
            ? null
            : FilledButton(
                onPressed: () {
                  final member = ref
                      .read(membershipControllerProvider.notifier)
                      .join(target.id, invitation: invitation);
                  if (member == null) return;
                  ref
                      .read(workspaceControllerProvider.notifier)
                      .selectWorkspace(target.id);
                  context.push('/workspaces/${target.id}');
                },
                child: Text(l10n.join),
              ),
      ),
    );
  }
}

class _PendingRequestTile extends ConsumerWidget {
  const _PendingRequestTile({required this.request, required this.workspace});

  final WorkspaceJoinRequest request;
  final SpiritualWorkspace? workspace;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    workspace?.name ?? l10n.workspaceUnavailable,
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                StatusChip(label: l10n.pending, tone: StatusTone.warning),
                const SizedBox(width: 6),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${l10n.requested} · ${shortDate(request.requestedAt)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: () => _confirmCancel(context, ref),
                child: Text(l10n.cancelRequest),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelRequestQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.back),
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
          .cancelJoinRequest(request.id);
    }
  }
}

class _LoginRequiredView extends StatelessWidget {
  const _LoginRequiredView({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_outline_rounded, size: 48),
          const SizedBox(height: 12),
          Text(
            l10n.loginRequired,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.createAccountToContinue,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => context.push('/auth/login'),
            child: Text(l10n.login),
          ),
          TextButton(
            onPressed: () => context.push('/auth/register'),
            child: Text(l10n.createAccount),
          ),
        ],
      ),
    ),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(label, style: Theme.of(context).textTheme.titleSmall),
  );
}
