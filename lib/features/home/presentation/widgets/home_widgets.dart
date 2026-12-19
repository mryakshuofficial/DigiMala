import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/localization_extensions.dart';
import '../../../notifications/providers/notification_controller.dart';
import '../../providers/home_controller.dart';

class HomeHeader extends ConsumerWidget {
  const HomeHeader({
    required this.greeting,
    required this.name,
    required this.initials,
    required this.workspaceLabel,
    super.key,
  });

  final String greeting;
  final String name;
  final String initials;
  final String workspaceLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final unreadCount = ref.watch(
      notificationControllerProvider.select((state) => state.unreadCount),
    );

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: theme.textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              ActionChip(
                avatar: const Icon(Icons.spa_rounded, size: 18),
                label: Text(workspaceLabel, overflow: TextOverflow.ellipsis),
                visualDensity: VisualDensity.compact,
                onPressed: () => context.push('/home/workspace'),
              ),
            ],
          ),
        ),
        Badge(
          label: Text('$unreadCount'),
          isLabelVisible: unreadCount > 0,
          child: IconButton.filledTonal(
            tooltip: context.l10n.notifications,
            onPressed: () => context.push('/home/notifications'),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: context.l10n.profile,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.go('/profile'),
            child: CircleAvatar(
              radius: 24,
              backgroundColor: scheme.primaryContainer,
              child: Text(
                initials,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: scheme.onPrimaryContainer,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class DailyProgressCard extends StatelessWidget {
  const DailyProgressCard({required this.state, super.key});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(l10n.today, style: theme.textTheme.titleMedium),
                ),
                _MetricChip(
                  icon: Icons.local_fire_department_rounded,
                  label: '${state.streakDays} ${l10n.days}',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                Text(
                  _formatNumber(state.todayCount),
                  style: theme.textTheme.displaySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Text(
                    '${l10n.target} ${_formatNumber(state.dailyTarget)}',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: state.dailyProgress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(999),
              backgroundColor: scheme.surfaceContainerHighest,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetricChip(
                  icon: Icons.flag_rounded,
                  label: l10n.target,
                  value: _formatNumber(state.dailyTarget),
                ),
                _MetricChip(
                  icon: Icons.all_inclusive_rounded,
                  label: l10n.malas,
                  value: '${state.malaCount}',
                ),
                _MetricChip(
                  icon: Icons.bolt_rounded,
                  label: l10n.streak,
                  value: '${state.streakDays}',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StartJapCard extends StatelessWidget {
  const StartJapCard({required this.state, super.key});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card(
      color: theme.colorScheme.primaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/mala'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: theme.colorScheme.primary,
                child: Icon(
                  Icons.self_improvement_rounded,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.startJap,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_homeMantraLabel(context, state.selectedMantra)} · ${state.beadCount} ${l10n.beads}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.play_arrow_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class QuickActionsGrid extends StatelessWidget {
  const QuickActionsGrid({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final actions = [
      QuickAction(l10n.join, Icons.group_add_rounded, '/home/join'),
      QuickAction(
        l10n.workspace,
        Icons.account_tree_rounded,
        '/home/workspace',
      ),
      QuickAction(l10n.history, Icons.history_rounded, '/home/history'),
      QuickAction(l10n.goals, Icons.flag_rounded, '/home/goals'),
      QuickAction(l10n.library, Icons.menu_book_rounded, '/library'),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 520 ? 4 : 2;
        return GridView.builder(
          itemCount: actions.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: columns == 4 ? 1.25 : 2.25,
          ),
          itemBuilder: (context, index) {
            final action = actions[index];
            return QuickActionItem(action: action);
          },
        );
      },
    );
  }
}

class QuickActionItem extends StatelessWidget {
  const QuickActionItem({required this.action, super.key});

  final QuickAction action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(action.route),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(action.icon, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  action.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class WorkspacePreviewCard extends StatelessWidget {
  const WorkspacePreviewCard({required this.workspace, super.key});

  final HomeWorkspace? workspace;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: workspace == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.joinWorkspace, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.push('/home/join'),
                          child: Text(l10n.join),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => context.push('/workspaces/create'),
                          child: Text(l10n.create),
                        ),
                      ),
                    ],
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: theme.colorScheme.secondaryContainer,
                        child: Icon(
                          Icons.temple_hindu_rounded,
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              workspace!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              '${_formatNumber(workspace!.members)} ${l10n.members}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/home/workspace'),
                        child: Text(l10n.view),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${_formatNumber(workspace!.todayJap)} ${l10n.japToday}',
                    style: theme.textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: workspace!.progress,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  if (workspace!.campaignName != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.campaign_outlined, size: 18),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            workspace!.campaignName!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge,
                          ),
                        ),
                        Text(
                          '${(workspace!.campaignProgress * 100).round()}%',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: workspace!.campaignProgress,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => context.go('/mala'),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(l10n.startJap),
                          ),
                        ),
                        const SizedBox(width: 8),
                        OutlinedButton(
                          onPressed: () => context.push(
                            '/workspaces/${workspace!.id}/campaigns/${workspace!.campaignId}',
                          ),
                          child: Text(l10n.view),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class DailyMantraCard extends StatefulWidget {
  const DailyMantraCard({super.key});

  @override
  State<DailyMantraCard> createState() => _DailyMantraCardState();
}

class _DailyMantraCardState extends State<DailyMantraCard> {
  var _playing = false;
  var _saved = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.dailyMantra, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              'Om Namah Shivaya',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                IconButton.filledTonal(
                  tooltip: l10n.play,
                  onPressed: () => setState(() => _playing = !_playing),
                  icon: Icon(
                    _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: l10n.save,
                  onPressed: () => setState(() => _saved = !_saved),
                  icon: Icon(
                    _saved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => context.go('/mala'),
                  icon: const Icon(Icons.self_improvement_rounded),
                  label: Text(l10n.startJap),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class UpcomingActivityCard extends StatelessWidget {
  const UpcomingActivityCard({required this.activity, super.key});

  final UpcomingActivity? activity;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.tertiaryContainer,
          child: Icon(
            activity == null
                ? Icons.event_busy_rounded
                : Icons.event_available_rounded,
            color: theme.colorScheme.onTertiaryContainer,
          ),
        ),
        title: Text(
          activity == null ? l10n.noActivity : activity!.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          activity == null
              ? l10n.upcoming
              : _formatDateTime(activity!.startDateTime),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: TextButton(
          onPressed: () => activity == null
              ? context.push('/home/goals')
              : context.push(
                  '/workspaces/${activity!.workspaceId}/events/${activity!.eventId}',
                ),
          child: Text(l10n.view),
        ),
      ),
    );
  }
}

class WeeklyProgressView extends StatelessWidget {
  const WeeklyProgressView({required this.state, super.key});

  final HomeState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final labels = [
      l10n.mondayShort,
      l10n.tuesdayShort,
      l10n.wednesdayShort,
      l10n.thursdayShort,
      l10n.fridayShort,
      l10n.saturdayShort,
      l10n.sundayShort,
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.weeklyProgress,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                Text(
                  '${state.completedGoals} ${l10n.ofText} 7 ${l10n.goalsCompleted}',
                  style: theme.textTheme.labelLarge,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var index = 0; index < labels.length; index++)
                  Expanded(
                    child: _DayProgress(
                      label: labels[index],
                      value: state.weeklyProgress[index],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DayProgress extends StatelessWidget {
  const _DayProgress({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: label,
      value: '${(value * 100).round()}%',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 54,
            width: 8,
            alignment: Alignment.bottomCenter,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(999),
            ),
            child: FractionallySizedBox(
              heightFactor: value.clamp(0, 1),
              child: Container(
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(label, maxLines: 1),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.icon, required this.label, this.value});

  final IconData icon;
  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(icon, size: 18),
      label: Text(value == null ? label : '$value $label'),
      visualDensity: VisualDensity.compact,
    );
  }
}

class QuickAction {
  const QuickAction(this.label, this.icon, this.route);

  final String label;
  final IconData icon;
  final String route;
}

String _formatNumber(int value) {
  final raw = value.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < raw.length; index++) {
    final remaining = raw.length - index;
    buffer.write(raw[index]);
    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }
  return buffer.toString();
}

String _homeMantraLabel(BuildContext context, String mantra) {
  final l10n = context.l10n;
  return switch (mantra) {
    'omNamahShivaya' => l10n.omNamahShivaya,
    'gayatri' => l10n.gayatriMantra,
    'hareKrishna' => l10n.hareKrishna,
    'custom' => l10n.customJap,
    _ => mantra,
  };
}

String _formatDateTime(DateTime value) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final hour12 = value.hour % 12 == 0 ? 12 : value.hour % 12;
  final minute = value.minute.toString().padLeft(2, '0');
  final period = value.hour >= 12 ? 'PM' : 'AM';
  return '${value.day} ${months[value.month - 1]} · $hour12:$minute $period';
}
