import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/jap_history_models.dart';
import '../providers/jap_history_controller.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final history = ref.watch(japHistoryControllerProvider);
    final stats = history.statistics(DashboardPeriod.all);
    final progress = history.dailyTarget <= 0
        ? 0.0
        : (stats.todayJap / history.dailyTarget).clamp(0, 1).toDouble();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.goals)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.dailyGoal,
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () =>
                              _editGoal(context, ref, history.dailyTarget),
                          icon: const Icon(Icons.edit_rounded),
                          label: Text(l10n.editGoal),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${stats.todayJap} / ${history.dailyTarget}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.local_fire_department_rounded),
                    title: Text(l10n.currentStreak),
                    trailing: Text('${stats.currentStreak} ${l10n.days}'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.emoji_events_outlined),
                    title: Text(l10n.bestStreak),
                    trailing: Text('${stats.bestStreak} ${l10n.days}'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.all_inclusive_rounded),
                    title: Text(l10n.totalMalas),
                    trailing: Text('${stats.totalMalas}'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => context.go('/mala'),
              icon: const Icon(Icons.self_improvement_rounded),
              label: Text(l10n.startJap),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editGoal(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) async {
    final custom = TextEditingController(text: '$current');
    var selected = const [108, 540, 1080, 5400].contains(current)
        ? current
        : -1;
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  sheetContext.l10n.editGoal,
                  style: Theme.of(sheetContext).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final preset in const [108, 540, 1080, 5400, -1])
                      ChoiceChip(
                        label: Text(
                          preset == -1 ? sheetContext.l10n.custom : '$preset',
                        ),
                        selected: selected == preset,
                        onSelected: (_) =>
                            setSheetState(() => selected = preset),
                      ),
                  ],
                ),
                if (selected == -1) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: custom,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: sheetContext.l10n.target,
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    final next = selected == -1
                        ? int.tryParse(custom.text.trim())
                        : selected;
                    if (next != null && next > 0) {
                      Navigator.of(sheetContext).pop(next);
                    }
                  },
                  child: Text(sheetContext.l10n.save),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    custom.dispose();
    if (result != null) {
      ref.read(japHistoryControllerProvider.notifier).setDailyTarget(result);
    }
  }
}
