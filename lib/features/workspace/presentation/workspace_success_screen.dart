import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../providers/workspace_controller.dart';
import '../services/workspace_share_service.dart';

class WorkspaceSuccessScreen extends ConsumerWidget {
  const WorkspaceSuccessScreen({required this.workspaceId, super.key});
  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(workspaceControllerProvider).byId(workspaceId);
    if (workspace == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final hasLogo =
        workspace.logoPath != null && File(workspace.logoPath!).existsSync();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundImage: hasLogo
                      ? FileImage(File(workspace.logoPath!))
                      : null,
                  child: hasLogo
                      ? null
                      : const Icon(Icons.check_rounded, size: 40),
                ),
                const SizedBox(height: 14),
                Text(
                  context.l10n.workspaceReady,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  workspace.name,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(workspace.type.name),
                const SizedBox(height: 22),
                SelectableText(
                  workspace.formattedCode,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: workspace.code),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(context.l10n.codeCopied)),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: Text(context.l10n.copyCode),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: () => WorkspaceShareService.share(workspace),
                      icon: const Icon(Icons.share_rounded),
                      label: Text(context.l10n.share),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: () =>
                      context.pushReplacement('/workspaces/${workspace.id}'),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  label: Text(context.l10n.openWorkspace),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
