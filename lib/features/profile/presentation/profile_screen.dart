import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/screen_padding.dart';
import '../../../design_system/widgets/section_header.dart';
import '../../../design_system/widgets/stat_card.dart';
import '../../../design_system/widgets/workspace_card.dart';
import '../../../features/auth/domain/auth_models.dart';
import '../../../features/auth/presentation/widgets/auth_widgets.dart';
import '../../../features/auth/providers/auth_controller.dart';
import '../../../features/history/domain/jap_history_models.dart';
import '../../../features/history/providers/jap_history_controller.dart';
import '../../../features/workspace/providers/membership_controller.dart';
import '../../../features/workspace/providers/workspace_controller.dart';
import '../../../l10n/localization_extensions.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final session = ref.watch(authControllerProvider).session;
    final isGuest = session.status == AuthSessionStatus.guest;
    final user = session.user;
    final history = ref.watch(japHistoryControllerProvider);
    final stats = history.statistics(DashboardPeriod.all);
    final workspaces = ref.watch(workspaceControllerProvider).workspaces;
    final membership = ref.watch(membershipControllerProvider);

    return ScreenPadding(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  isGuest ? 'G' : user?.initials ?? 'DM',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isGuest
                          ? l10n.guest
                          : user?.fullName ?? l10n.digiMalaUser,
                      style: theme.textTheme.titleLarge,
                    ),
                    Text(
                      isGuest
                          ? l10n.guestMode
                          : user?.displayIdentifier ?? l10n.account,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: l10n.settings,
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.settings_rounded),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (isGuest)
            _GuestAccountCard()
          else
            _EditProfileCard(currentName: user?.fullName ?? ''),
          const SizedBox(height: 24),
          _ProfileStats(
            sessionCount: history.entries.length,
            totalMalas: stats.totalMalas,
            streakDays: stats.currentStreak,
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.workspaces),
          const SizedBox(height: 12),
          if (workspaces.isEmpty)
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_tree_outlined),
                title: Text(l10n.joinWorkspace),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => context.push('/home/workspace'),
              ),
            )
          else
            for (final ws in workspaces.take(4)) ...[
              WorkspaceCard(
                title: ws.name,
                subtitle: l10n.joined,
                trailing: '${membership.activeMembersOf(ws.id).length}',
                onTap: () => context.push('/workspaces/${ws.id}'),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push('/home/join'),
            icon: const Icon(Icons.group_add_outlined),
            label: Text(l10n.joinWorkspaceTitle),
          ),
          const SizedBox(height: 24),
          SectionHeader(title: l10n.achievements),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (history.entries.isNotEmpty)
                Chip(
                  avatar: const Icon(Icons.spa_rounded),
                  label: Text(l10n.firstJap),
                ),
              if (stats.totalMalas >= 1)
                Chip(
                  avatar: const Icon(Icons.all_inclusive_rounded),
                  label: Text('${stats.totalMalas} ${l10n.malas}'),
                ),
              if (stats.bestStreak >= 7)
                Chip(
                  avatar: const Icon(Icons.local_fire_department_rounded),
                  label: Text(l10n.sevenDayStreak),
                ),
              if (workspaces.isNotEmpty)
                Chip(
                  avatar: const Icon(Icons.groups_rounded),
                  label: Text('${workspaces.length} ${l10n.workspaces}'),
                ),
              if (history.entries.isEmpty && workspaces.isEmpty)
                Chip(
                  avatar: const Icon(Icons.flag_outlined),
                  label: Text(l10n.startJap),
                ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: Text(l10n.japHistory),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/history'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(l10n.spiritualLibrary),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/library'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.settings_rounded),
                  title: Text(l10n.settings),
                  subtitle: Text('${l10n.appearance}, ${l10n.language}'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/settings'),
                ),
                if (user?.isSuperAdmin ?? false) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_rounded),
                    title: Text(l10n.platformAdmin),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.push('/admin/platform'),
                  ),
                ],
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout_rounded),
                  title: Text(l10n.signOut),
                  onTap: () => _confirmSignOut(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOut),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.notNow),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        context.go('/auth');
      }
    }
  }
}

class _GuestAccountCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.editProfile),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => showLoginRequiredSheet(context),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => context.go('/auth/login'),
                    child: Text(l10n.login),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: () => context.go('/auth/register'),
                    child: Text(l10n.createAccount),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EditProfileCard extends ConsumerWidget {
  const _EditProfileCard({required this.currentName});

  final String currentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.edit_outlined),
        title: Text(l10n.editProfile),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _openEditSheet(context, ref),
      ),
    );
  }

  Future<void> _openEditSheet(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final nameController = TextEditingController(text: currentName);
    final updated = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            20 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.editProfile,
                style: Theme.of(sheetContext).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: l10n.fullName,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final next = nameController.text.trim();
                  if (next.isNotEmpty) {
                    Navigator.of(sheetContext).pop(next);
                  }
                },
                child: Text(l10n.save),
              ),
            ],
          ),
        ),
      ),
    );
    nameController.dispose();
    if (updated != null && context.mounted) {
      final ok = await ref
          .read(authControllerProvider.notifier)
          .updateProfile(fullName: updated);
      if (context.mounted && ok) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.success)));
      }
    }
  }
}

class _ProfileStats extends StatelessWidget {
  const _ProfileStats({
    required this.sessionCount,
    required this.totalMalas,
    required this.streakDays,
  });

  final int sessionCount;
  final int totalMalas;
  final int streakDays;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 520;
        return GridView.count(
          crossAxisCount: isWide ? 3 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: isWide ? 1.05 : 0.72,
          children: [
            StatCard(
              title: l10n.japCount,
              value: '$sessionCount',
              subtitle: l10n.sessions,
              icon: Icons.self_improvement_rounded,
            ),
            StatCard(
              title: l10n.malas,
              value: '$totalMalas',
              subtitle: l10n.completed,
              icon: Icons.all_inclusive_rounded,
            ),
            StatCard(
              title: l10n.streak,
              value: '$streakDays',
              subtitle: l10n.days,
              icon: Icons.local_fire_department_rounded,
            ),
          ],
        );
      },
    );
  }
}
