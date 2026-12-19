import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/screen_padding.dart';
import '../../../l10n/localization_extensions.dart';
import '../../history/domain/jap_history_models.dart';
import '../../history/providers/jap_history_controller.dart';
import '../../workspace/presentation/our_dashboard_view.dart';
import '../../world/presentation/world_dashboard_view.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  var _segment = 'my';
  var _period = DashboardPeriod.today;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final history = ref.watch(japHistoryControllerProvider);
    final stats = history.statistics(_period);
    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dashboard,
                  style: theme.textTheme.headlineSmall,
                ),
              ),
              IconButton.filledTonal(
                tooltip: l10n.japHistory,
                onPressed: () => context.push('/history'),
                icon: const Icon(Icons.history_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(value: 'my', label: Text(l10n.my)),
              ButtonSegment(value: 'our', label: Text(l10n.our)),
              ButtonSegment(value: 'world', label: Text(l10n.world)),
            ],
            selected: {_segment},
            onSelectionChanged: (value) =>
                setState(() => _segment = value.first),
          ),
          const SizedBox(height: 14),
          if (_segment == 'my') ...[
            _PeriodSelector(
              value: _period,
              onChanged: (value) => setState(() => _period = value),
            ),
            const SizedBox(height: 14),
            _StatsGrid(stats: stats),
            const SizedBox(height: 12),
            _GoalCard(
              stats: stats,
              onEdit: () => _editGoal(context, history.dailyTarget),
            ),
            const SizedBox(height: 12),
            _WeeklyProgress(stats: stats),
            const SizedBox(height: 12),
            _Achievements(stats: history.statistics(DashboardPeriod.all)),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => context.push('/history'),
              icon: const Icon(Icons.history_rounded),
              label: Text(l10n.japHistory),
            ),
          ] else if (_segment == 'our')
            const OurDashboardView()
          else
            const WorldDashboardView(),
        ],
      ),
    );
  }

  Future<void> _editGoal(BuildContext context, int current) async {
    final custom = TextEditingController();
    var selected = const [108, 540, 1080, 5400].contains(current)
        ? current
        : -1;
    final result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              20 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n.editGoal,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [108, 540, 1080, 5400, -1]
                      .map(
                        (value) => ChoiceChip(
                          label: Text(
                            value == -1
                                ? context.l10n.customJap
                                : _number(value),
                          ),
                          selected: selected == value,
                          onSelected: (_) =>
                              setSheetState(() => selected = value),
                        ),
                      )
                      .toList(),
                ),
                if (selected == -1) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: custom,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: context.l10n.dailyTarget,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () {
                    final value = selected == -1
                        ? int.tryParse(custom.text.trim())
                        : selected;
                    if (value != null && value > 0) {
                      Navigator.of(context).pop(value);
                    }
                  },
                  child: Text(context.l10n.save),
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

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.value, required this.onChanged});
  final DashboardPeriod value;
  final ValueChanged<DashboardPeriod> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: SegmentedButton<DashboardPeriod>(
      showSelectedIcon: false,
      segments: [
        ButtonSegment(
          value: DashboardPeriod.today,
          label: Text(context.l10n.today),
        ),
        ButtonSegment(
          value: DashboardPeriod.sevenDays,
          label: Text(context.l10n.sevenDays),
        ),
        ButtonSegment(
          value: DashboardPeriod.thirtyDays,
          label: Text(context.l10n.thirtyDays),
        ),
        ButtonSegment(
          value: DashboardPeriod.all,
          label: Text(context.l10n.all),
        ),
      ],
      selected: {value},
      onSelectionChanged: (selection) => onChanged(selection.first),
    ),
  );
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});
  final PersonalStatistics stats;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = [
      (l10n.todayJap, _number(stats.todayJap), Icons.today_rounded),
      (l10n.totalJap, _number(stats.totalJap), Icons.touch_app_rounded),
      (l10n.totalMalas, _number(stats.totalMalas), Icons.all_inclusive_rounded),
      (
        l10n.currentStreak,
        '${stats.currentStreak}',
        Icons.local_fire_department_rounded,
      ),
      (l10n.bestStreak, '${stats.bestStreak}', Icons.emoji_events_rounded),
      (l10n.timeSpent, _duration(stats.duration), Icons.schedule_rounded),
    ];
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.65,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(item.$3, color: Theme.of(context).colorScheme.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        child: Text(
                          item.$2,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        item.$1,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.stats, required this.onEdit});
  final PersonalStatistics stats;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.dailyTarget,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              IconButton(
                tooltip: context.l10n.editGoal,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded),
              ),
            ],
          ),
          LinearProgressIndicator(
            value: stats.targetProgress,
            minHeight: 10,
            borderRadius: BorderRadius.circular(99),
          ),
          const SizedBox(height: 8),
          Text('${_number(stats.todayJap)} / ${_number(stats.dailyTarget)}'),
        ],
      ),
    ),
  );
}

class _WeeklyProgress extends StatelessWidget {
  const _WeeklyProgress({required this.stats});
  final PersonalStatistics stats;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.weeklyProgress,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final value = stats.sevenDayTotals[index];
                final day = now.subtract(Duration(days: 6 - index));
                final progress = (value / stats.dailyTarget)
                    .clamp(0.04, 1)
                    .toDouble();
                final complete = value >= stats.dailyTarget;
                return Expanded(
                  child: Column(
                    children: [
                      SizedBox(
                        height: 78,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: 70 * progress,
                            width: 18,
                            decoration: BoxDecoration(
                              color: complete
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(
                                      context,
                                    ).colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(99),
                              border: index == 6
                                  ? Border.all(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.tertiary,
                                      width: 2,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _dayLabel(day.weekday),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                      FittedBox(
                        child: Text(
                          _compact(value),
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _Achievements extends StatelessWidget {
  const _Achievements({required this.stats});
  final PersonalStatistics stats;

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        context.l10n.firstJap,
        stats.totalJap > 0,
        stats.totalJap.clamp(0, 1) / 1,
      ),
      (
        context.l10n.firstMala,
        stats.totalMalas > 0,
        stats.totalMalas.clamp(0, 1) / 1,
      ),
      (
        context.l10n.sevenDayStreak,
        stats.bestStreak >= 7,
        stats.bestStreak.clamp(0, 7) / 7,
      ),
      (
        '108 ${context.l10n.malas}',
        stats.totalMalas >= 108,
        stats.totalMalas.clamp(0, 108) / 108,
      ),
      (
        '10,000 ${context.l10n.totalJap}',
        stats.totalJap >= 10000,
        stats.totalJap.clamp(0, 10000) / 10000,
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.l10n.achievements,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final item in items)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  item.$2 ? Icons.verified_rounded : Icons.lock_outline_rounded,
                ),
                title: Text(item.$1),
                trailing: SizedBox(
                  width: 64,
                  child: LinearProgressIndicator(value: item.$3.toDouble()),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

String _duration(Duration value) {
  if (value.inHours > 0) {
    return '${value.inHours}h ${value.inMinutes.remainder(60)}m';
  }
  return '${value.inMinutes}m';
}

String _number(int value) => value.toString().replaceAllMapped(
  RegExp(r'\B(?=(\d{3})+(?!\d))'),
  (_) => ',',
);
String _compact(int value) => value >= 1000
    ? '${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}k'
    : '$value';
String _dayLabel(int weekday) =>
    const ['M', 'T', 'W', 'T', 'F', 'S', 'S'][weekday - 1];
