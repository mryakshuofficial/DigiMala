import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/workspace_models.dart';
import '../providers/membership_controller.dart';
import '../providers/workspace_controller.dart';
import 'widgets/membership_widgets.dart';

class WorkspaceListScreen extends ConsumerWidget {
  const WorkspaceListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workspaceControllerProvider);
    final membership = ref.watch(membershipControllerProvider);
    final identity = ref.watch(currentMemberIdentityProvider);
    final l10n = context.l10n;
    final theme = Theme.of(context);
    // A workspace with an open request is listed separately and cannot be
    // selected until it is approved.
    final pendingIds = identity == null
        ? const <String>{}
        : {
            for (final request in membership.pendingRequestsOfUser(
              identity.userId,
            ))
              request.workspaceId,
          };
    final available = <SpiritualWorkspace>[];
    final pending = <SpiritualWorkspace>[];
    for (final workspace in state.workspaces) {
      if (pendingIds.contains(workspace.id)) {
        pending.add(workspace);
      } else {
        available.add(workspace);
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(l10n.myWorkspaces)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/workspaces/create'),
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.createWorkspace),
      ),
      body: SafeArea(
        child: state.workspaces.isEmpty && state.draft == null
            ? _EmptyWorkspace(
                onCreate: () => context.push('/workspaces/create'),
                onJoin: () => context.push('/home/join'),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                children: [
                  if (state.draft?.hasContent == true)
                    Card(
                      child: ListTile(
                        leading: const Icon(Icons.edit_note_rounded),
                        title: Text(l10n.resumeDraft),
                        subtitle: Text(
                          state.draft!.name.isEmpty
                              ? l10n.createWorkspace
                              : state.draft!.name,
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push('/workspaces/create'),
                      ),
                    ),
                  Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.person_rounded),
                      ),
                      title: Text(l10n.personal),
                      trailing: state.selectedWorkspaceId == null
                          ? const Icon(Icons.check_circle_rounded)
                          : null,
                      onTap: () {
                        ref
                            .read(workspaceControllerProvider.notifier)
                            .selectWorkspace(null);
                        context.go('/home');
                      },
                    ),
                  ),
                  for (final workspace in available)
                    Card(
                      child: ListTile(
                        leading: _WorkspaceAvatar(
                          path: workspace.logoPath,
                          name: workspace.name,
                        ),
                        title: Text(workspace.name),
                        subtitle: Text(workspace.formattedCode),
                        trailing: state.selectedWorkspaceId == workspace.id
                            ? const Icon(Icons.check_circle_rounded)
                            : const Icon(Icons.chevron_right_rounded),
                        onTap: () {
                          ref
                              .read(workspaceControllerProvider.notifier)
                              .selectWorkspace(workspace.id);
                          context.push('/workspaces/${workspace.id}');
                        },
                      ),
                    ),
                  if (pending.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(l10n.pending, style: theme.textTheme.titleSmall),
                    const SizedBox(height: 6),
                    for (final workspace in pending)
                      Card(
                        child: ListTile(
                          enabled: false,
                          leading: _WorkspaceAvatar(
                            path: workspace.logoPath,
                            name: workspace.name,
                          ),
                          title: Text(workspace.name),
                          trailing: StatusChip(
                            label: l10n.pending,
                            tone: StatusTone.warning,
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/home/join'),
                    icon: const Icon(Icons.group_add_outlined),
                    label: Text(l10n.joinWorkspace),
                  ),
                ],
              ),
      ),
    );
  }
}

class _EmptyWorkspace extends StatelessWidget {
  const _EmptyWorkspace({required this.onCreate, required this.onJoin});
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.account_tree_outlined, size: 52),
          const SizedBox(height: 12),
          Text(
            context.l10n.myWorkspaces,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded),
            label: Text(context.l10n.createWorkspace),
          ),
          TextButton.icon(
            onPressed: onJoin,
            icon: const Icon(Icons.group_add_outlined),
            label: Text(context.l10n.joinWorkspace),
          ),
        ],
      ),
    ),
  );
}

class _WorkspaceAvatar extends StatelessWidget {
  const _WorkspaceAvatar({required this.path, required this.name});
  final String? path;
  final String name;

  @override
  Widget build(BuildContext context) {
    if (path != null && File(path!).existsSync()) {
      return CircleAvatar(backgroundImage: FileImage(File(path!)));
    }
    return CircleAvatar(child: Text(name.characters.first.toUpperCase()));
  }
}
