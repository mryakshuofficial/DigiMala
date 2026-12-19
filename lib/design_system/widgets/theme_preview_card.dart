import 'package:flutter/material.dart';

import '../../l10n/localization_extensions.dart';

class ThemePreviewCard extends StatelessWidget {
  const ThemePreviewCard({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.livePreview, style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: 0.64,
              minHeight: 10,
              borderRadius: BorderRadius.circular(999),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                Chip(
                  avatar: const Icon(Icons.local_fire_department_rounded),
                  label: Text(l10n.sevenDayStreak),
                  backgroundColor: theme.colorScheme.primaryContainer,
                ),
                Chip(
                  avatar: const Icon(Icons.groups_rounded),
                  label: Text(l10n.workspace),
                  backgroundColor: theme.colorScheme.secondaryContainer,
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(l10n.continueMala),
            ),
          ],
        ),
      ),
    );
  }
}
