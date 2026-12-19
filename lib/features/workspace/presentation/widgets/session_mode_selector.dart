import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../domain/campaign_models.dart';
import '../../providers/campaign_controller.dart';
import '../../providers/mala_session_context_controller.dart';
import '../../providers/workspace_controller.dart';
import '../../providers/workspace_dashboard_controller.dart';

/// One compact chip on the Mala screen showing where the current session's
/// jap will be counted. Hidden entirely when the user has no workspace.
class SessionModeSelector extends ConsumerWidget {
  const SessionModeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final workspaces = ref.watch(workspaceControllerProvider);
    final sessionContext = ref.watch(malaSessionContextProvider);
    final campaigns = ref.watch(campaignControllerProvider);
    final joinable = [
      for (final workspace in workspaces.workspaces)
        if (ref.watch(workspaceViewerRoleProvider(workspace.id)) != null)
          workspace,
    ];
    if (joinable.isEmpty) return const SizedBox.shrink();

    final workspace = workspaces.byId(sessionContext.workspaceId);
    final campaign = campaigns.byId(sessionContext.campaignId);
    final label = switch (sessionContext.mode) {
      MalaSessionMode.personal => l10n.personal,
      MalaSessionMode.workspace => workspace?.name ?? l10n.workspaceMode,
      MalaSessionMode.campaign => campaign?.name ?? l10n.campaignMode,
    };
    final icon = switch (sessionContext.mode) {
      MalaSessionMode.personal => Icons.person_outline_rounded,
      MalaSessionMode.workspace => Icons.groups_outlined,
      MalaSessionMode.campaign => Icons.campaign_outlined,
    };

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label, overflow: TextOverflow.ellipsis),
        onPressed: () => _showPicker(context),
      ),
    );
  }

  Future<void> _showPicker(BuildContext context) async {
    final l10n = context.l10n;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => Consumer(
        builder: (sheetContext, sheetRef, _) {
          final state = sheetRef.watch(malaSessionContextProvider);
          final controller = sheetRef.read(malaSessionContextProvider.notifier);
          final workspaces = sheetRef.watch(workspaceControllerProvider);
          final campaigns = sheetRef.watch(campaignControllerProvider);
          return SafeArea(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                    child: Text(
                      l10n.countsToward,
                      style: Theme.of(sheetContext).textTheme.titleMedium,
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: Text(l10n.personal),
                    trailing: state.isPersonal
                        ? const Icon(Icons.check_circle_rounded)
                        : null,
                    onTap: () {
                      controller.selectPersonal();
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                  for (final workspace in workspaces.workspaces)
                    if (sheetRef.watch(
                          workspaceViewerRoleProvider(workspace.id),
                        ) !=
                        null) ...[
                      ListTile(
                        leading: const Icon(Icons.groups_outlined),
                        title: Text(workspace.name),
                        subtitle: Text(l10n.workspaceMode),
                        trailing:
                            state.mode == MalaSessionMode.workspace &&
                                state.workspaceId == workspace.id
                            ? const Icon(Icons.check_circle_rounded)
                            : null,
                        onTap: () {
                          controller.selectWorkspace(workspace.id);
                          Navigator.of(sheetContext).pop();
                        },
                      ),
                      for (final campaign in campaigns.activeOf(workspace.id))
                        ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: 40,
                            right: 16,
                          ),
                          leading: const Icon(Icons.campaign_outlined),
                          title: Text(campaign.name),
                          subtitle: Text(l10n.campaignMode),
                          trailing: state.campaignId == campaign.id
                              ? const Icon(Icons.check_circle_rounded)
                              : null,
                          onTap: () {
                            controller.selectCampaign(
                              workspace.id,
                              campaign.id,
                            );
                            Navigator.of(sheetContext).pop();
                          },
                        ),
                    ],
                  const SizedBox(height: 12),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
