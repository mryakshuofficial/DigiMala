import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/localization_extensions.dart';
import '../../mala/providers/mala_controller.dart';
import '../domain/jap_history_models.dart';
import '../providers/jap_history_controller.dart';

class JapHistoryScreen extends ConsumerStatefulWidget {
  const JapHistoryScreen({super.key});

  @override
  ConsumerState<JapHistoryScreen> createState() => _JapHistoryScreenState();
}

class _JapHistoryScreenState extends ConsumerState<JapHistoryScreen> {
  var _filter = HistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(japHistoryControllerProvider).entries;
    final entries = all
        .where(
          (item) => switch (_filter) {
            HistoryFilter.all => true,
            HistoryFilter.personal =>
              item.sessionType == JapSessionType.personal,
            HistoryFilter.workspace =>
              item.sessionType == JapSessionType.workspace,
            HistoryFilter.completed => item.isCompleted,
          },
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.japHistory),
        leading: const BackButton(),
      ),
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 54,
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                scrollDirection: Axis.horizontal,
                children: HistoryFilter.values
                    .map(
                      (filter) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_filterLabel(context, filter)),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            Expanded(
              child: entries.isEmpty
                  ? _EmptyHistory(onStart: () => context.go('/mala'))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: entries.length,
                      itemBuilder: (context, index) => _HistoryCard(
                        entry: entries[index],
                        onTap: () => _showDetails(entries[index]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDetails(JapHistoryEntry entry) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                entry.japName,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 10),
              _DetailRow(
                Icons.calendar_today_rounded,
                context.l10n.date,
                DateFormat.yMMMd(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(entry.startedAt),
              ),
              _DetailRow(
                Icons.schedule_rounded,
                context.l10n.startTime,
                DateFormat.jm(
                  Localizations.localeOf(context).toLanguageTag(),
                ).format(entry.startedAt),
              ),
              _DetailRow(
                Icons.timer_outlined,
                context.l10n.duration,
                _formatDuration(entry.duration),
              ),
              _DetailRow(
                Icons.circle_outlined,
                context.l10n.beadCount,
                '${entry.beadTarget}',
              ),
              _DetailRow(
                Icons.touch_app_rounded,
                context.l10n.totalJap,
                '${entry.totalJap}',
              ),
              _DetailRow(
                Icons.all_inclusive_rounded,
                context.l10n.totalMalas,
                '${entry.completedMalas}',
              ),
              _DetailRow(
                Icons.person_outline_rounded,
                context.l10n.sessionType,
                entry.sessionType == JapSessionType.personal
                    ? context.l10n.personal
                    : context.l10n.workspace,
              ),
              _DetailRow(
                Icons.record_voice_over_rounded,
                context.l10n.voice,
                entry.voiceLanguage == null
                    ? context.l10n.silent
                    : entry.voiceId ?? entry.voiceLanguage!.locale,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _delete(entry),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: Text(context.l10n.delete),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () {
                        ref
                            .read(malaControllerProvider.notifier)
                            .startFromHistory(entry.japDefinition);
                        Navigator.of(context).pop();
                        context.go('/mala');
                      },
                      icon: const Icon(Icons.replay_rounded),
                      label: Text(context.l10n.repeatJap),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(JapHistoryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteSessionQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      ref.read(japHistoryControllerProvider.notifier).delete(entry.id);
      Navigator.of(context).pop();
    }
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry, required this.onTap});
  final JapHistoryEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        child: Icon(
          entry.isCompleted ? Icons.check_rounded : Icons.spa_rounded,
        ),
      ),
      title: Text(entry.japName, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${DateFormat.MMMd(Localizations.localeOf(context).toLanguageTag()).add_jm().format(entry.startedAt)} · ${_formatDuration(entry.duration)}',
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '${entry.totalJap}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            '${entry.completedMalas} ${context.l10n.malas}',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => ListTile(
    dense: true,
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(label),
    trailing: SizedBox(
      width: 140,
      child: Text(
        value,
        textAlign: TextAlign.end,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  );
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.history_rounded, size: 48),
        const SizedBox(height: 10),
        Text(
          context.l10n.noJapYet,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          onPressed: onStart,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(context.l10n.startJap),
        ),
      ],
    ),
  );
}

String _filterLabel(BuildContext context, HistoryFilter filter) =>
    switch (filter) {
      HistoryFilter.all => context.l10n.all,
      HistoryFilter.personal => context.l10n.personal,
      HistoryFilter.workspace => context.l10n.workspace,
      HistoryFilter.completed => context.l10n.completed,
    };

String _formatDuration(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return value.inHours > 0
      ? '${value.inHours}:$minutes:$seconds'
      : '$minutes:$seconds';
}
