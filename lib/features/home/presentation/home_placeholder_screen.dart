import 'package:flutter/material.dart';

import '../../../l10n/localization_extensions.dart';

enum HomePlaceholderKind { notifications, join, workspace, history, goals }

class HomePlaceholderScreen extends StatelessWidget {
  const HomePlaceholderScreen({required this.kind, super.key});

  final HomePlaceholderKind kind;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final icon = switch (kind) {
      HomePlaceholderKind.notifications => Icons.notifications_rounded,
      HomePlaceholderKind.join => Icons.group_add_rounded,
      HomePlaceholderKind.workspace => Icons.account_tree_rounded,
      HomePlaceholderKind.history => Icons.history_rounded,
      HomePlaceholderKind.goals => Icons.flag_rounded,
    };
    final title = switch (kind) {
      HomePlaceholderKind.notifications => l10n.notifications,
      HomePlaceholderKind.join => l10n.join,
      HomePlaceholderKind.workspace => l10n.workspace,
      HomePlaceholderKind.history => l10n.history,
      HomePlaceholderKind.goals => l10n.goals,
    };

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 42,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Icon(
                    icon,
                    size: 40,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 18),
                Text(title, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 6),
                Text(
                  l10n.comingSoon,
                  style: theme.textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: Text(l10n.back),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
