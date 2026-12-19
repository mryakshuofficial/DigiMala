import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/screen_padding.dart';
import '../../../l10n/localization_extensions.dart';
import '../../workspace/providers/workspace_controller.dart';
import 'community_feed_view.dart';

/// The Community tab. Depends entirely on the currently selected workspace —
/// personal mode never shows fake posts.
class CommunityScreen extends ConsumerWidget {
  const CommunityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceControllerProvider).selectedWorkspace;
    if (workspace == null) {
      return const ScreenPadding(child: _WorkspaceRequiredCard());
    }
    return CommunityFeedView(workspace: workspace);
  }
}

class _WorkspaceRequiredCard extends StatelessWidget {
  const _WorkspaceRequiredCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 18),
        child: Column(
          children: [
            const Icon(Icons.groups_rounded, size: 42),
            const SizedBox(height: 10),
            Text(
              l10n.workspaceRequired,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.push('/home/workspace'),
              icon: const Icon(Icons.swap_horiz_rounded),
              label: Text(l10n.selectWorkspace),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () => context.push('/home/join'),
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(l10n.join),
                ),
                TextButton.icon(
                  onPressed: () => context.push('/workspaces/create'),
                  icon: const Icon(Icons.add_rounded),
                  label: Text(l10n.create),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
