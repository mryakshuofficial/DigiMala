import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/notification_models.dart';
import '../providers/notification_controller.dart';
import 'widgets/notification_widgets.dart';

/// Compact local notification history. Everything shown here was created by
/// this app on this device — there is no server inbox behind it.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final state = ref.watch(notificationControllerProvider);
    final controller = ref.read(notificationControllerProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notifications),
        actions: [
          IconButton(
            tooltip: l10n.notificationSettings,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => context.push('/notifications/settings'),
          ),
          if (state.history.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'markAll') controller.markAllRead();
                if (value == 'clear') _confirmClear(context, controller);
              },
              itemBuilder: (menuContext) => [
                PopupMenuItem(value: 'markAll', child: Text(l10n.markAllRead)),
                PopupMenuItem(value: 'clear', child: Text(l10n.clear)),
              ],
            ),
        ],
      ),
      body: SafeArea(
        child: state.history.isEmpty
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.notifications_none_rounded, size: 44),
                    const SizedBox(height: 8),
                    Text(l10n.noNotifications),
                  ],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                itemCount: state.history.length,
                separatorBuilder: (context, index) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final item = state.history[index];
                  return _NotificationTile(
                    item: item,
                    onTap: () {
                      controller.markRead(item.id);
                      final route = item.route;
                      if (route != null) context.push(route);
                    },
                  );
                },
              ),
      ),
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    NotificationController controller,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.clearHistoryQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.clear),
          ),
        ],
      ),
    );
    if (confirmed ?? false) controller.clearHistory();
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, required this.onTap});

  final AppNotification item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Card(
      color: item.isRead
          ? null
          : theme.colorScheme.primaryContainer.withValues(alpha: 0.25),
      child: ListTile(
        leading: Icon(notificationCategoryIcon(item.category)),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: item.isRead
              ? null
              : const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: item.body == null
            ? Text(notificationCategoryLabel(l10n, item.category))
            : Text(item.body!, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              shortNotificationAge(item.createdAt),
              style: theme.textTheme.bodySmall,
            ),
            if (!item.isRead)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
