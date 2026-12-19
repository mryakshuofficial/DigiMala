import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/backend/backend_environment.dart';
import '../../../core/backend/supabase_status.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../l10n/localization_extensions.dart';
import '../../auth/presentation/auth_validators.dart';
import '../../auth/providers/auth_controller.dart';
import '../../history/providers/jap_history_controller.dart';
import '../../mala/providers/mala_controller.dart';
import '../../notifications/domain/notification_models.dart';
import '../../notifications/providers/notification_controller.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/services/workspace_share_service.dart';
import '../domain/advanced_settings_models.dart';
import '../providers/advanced_settings_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final advanced = ref.watch(advancedSettingsControllerProvider);
    final advancedController = ref.read(
      advancedSettingsControllerProvider.notifier,
    );
    final mala = ref.watch(malaControllerProvider);
    final malaController = ref.read(malaControllerProvider.notifier);
    final notifications = ref.watch(notificationControllerProvider).preferences;
    final notificationController = ref.read(
      notificationControllerProvider.notifier,
    );
    final sync = ref.watch(syncControllerProvider);
    final backend = ref.watch(backendEnvironmentProvider);
    final supabaseStatus = ref.watch(supabaseConnectionStatusProvider);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: l10n.back,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/profile');
            }
          },
        ),
        title: Text(l10n.advancedSettings),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _Section(
              title: l10n.account,
              children: [
                _NavTile(
                  icon: Icons.person_outline_rounded,
                  title: l10n.profile,
                  onTap: () => context.go('/profile'),
                ),
                _ActionTile(
                  icon: Icons.lock_reset_rounded,
                  title: l10n.changePassword,
                  onTap: () => _showChangePassword(context, ref),
                ),
                _InfoTile(
                  icon: Icons.alternate_email_rounded,
                  title: l10n.emailMobile,
                  value:
                      ref
                          .watch(authControllerProvider)
                          .session
                          .user
                          ?.displayIdentifier ??
                      l10n.guest,
                ),
                _InfoTile(
                  icon: Icons.devices_rounded,
                  title: l10n.activeSessions,
                  value: backend.canUseSupabase
                      ? 'Supabase HYBRID'
                      : l10n.localOnly,
                ),
                _ActionTile(
                  icon: Icons.logout_rounded,
                  title: l10n.logout,
                  onTap: () async {
                    await ref.read(authControllerProvider.notifier).signOut();
                    if (context.mounted) context.go('/auth');
                  },
                ),
                _ActionTile(
                  icon: Icons.delete_outline_rounded,
                  title: l10n.deleteAccount,
                  danger: true,
                  onTap: () => _confirmDeleteAccount(context, ref),
                ),
              ],
            ),
            _Section(
              title: l10n.appearance,
              children: [
                _NavTile(
                  icon: Icons.contrast_rounded,
                  title: l10n.themeMode,
                  onTap: () => context.push('/settings/appearance'),
                ),
                _SwitchTile(
                  icon: Icons.color_lens_outlined,
                  title: l10n.dynamicPrimaryColor,
                  value: advanced.dynamicPrimaryColor,
                  onChanged: advancedController.setDynamicPrimaryColor,
                ),
                _ChoiceTile<AppFontSize>(
                  icon: Icons.format_size_rounded,
                  title: l10n.fontSize,
                  value: advanced.fontSize,
                  values: AppFontSize.values,
                  labelFor: (value) => _fontSizeLabel(l10n, value),
                  onChanged: advancedController.setFontSize,
                ),
                _NavTile(
                  icon: Icons.motion_photos_off_rounded,
                  title: l10n.reducedMotion,
                  onTap: () => context.push('/settings/appearance'),
                ),
                _NavTile(
                  icon: Icons.translate_rounded,
                  title: l10n.language,
                  onTap: () => context.push('/settings/language'),
                ),
              ],
            ),
            _Section(
              title: l10n.malaAndJap,
              children: [
                _NavTile(
                  icon: Icons.spa_rounded,
                  title: l10n.defaultJap,
                  onTap: () => context.push('/settings/jap-voice'),
                ),
                _NavTile(
                  icon: Icons.circle_outlined,
                  title: l10n.defaultBeads,
                  onTap: () => context.push('/settings/jap-voice'),
                ),
                _SwitchTile(
                  icon: Icons.volume_up_rounded,
                  title: l10n.sound,
                  value: mala.soundEnabled,
                  onChanged: malaController.setSoundEnabled,
                ),
                _SwitchTile(
                  icon: Icons.vibration_rounded,
                  title: l10n.vibration,
                  value: mala.vibrationEnabled,
                  onChanged: malaController.setVibrationEnabled,
                ),
                _SwitchTile(
                  icon: Icons.record_voice_over_rounded,
                  title: l10n.voice,
                  value: mala.selectedJap.voiceEnabled,
                  onChanged: malaController.setVoiceEnabled,
                ),
                _NavTile(
                  icon: Icons.translate_rounded,
                  title: l10n.voiceLanguage,
                  onTap: () => context.push('/settings/jap-voice'),
                ),
                _NavTile(
                  icon: Icons.speed_rounded,
                  title: l10n.voiceSpeed,
                  onTap: () => context.push('/settings/jap-voice'),
                ),
                _NavTile(
                  icon: Icons.repeat_rounded,
                  title: l10n.speakInterval,
                  onTap: () => context.push('/settings/jap-voice'),
                ),
                _NavTile(
                  icon: Icons.fingerprint_rounded,
                  title: l10n.fingerprintMala,
                  onTap: () => context.push('/settings/fingerprint-mala'),
                ),
              ],
            ),
            _Section(
              title: l10n.notifications,
              children: [
                for (final category in [
                  NotificationCategory.dailyJap,
                  NotificationCategory.dailyGoal,
                  NotificationCategory.streak,
                  NotificationCategory.event,
                  NotificationCategory.workspaceUpdates,
                  NotificationCategory.campaignUpdates,
                  NotificationCategory.announcements,
                ])
                  _SwitchTile(
                    icon: _notificationIcon(category),
                    title: _notificationLabel(l10n, category),
                    value: notifications.isEnabled(category),
                    onChanged: (value) => notificationController
                        .setCategoryEnabled(category, value),
                  ),
                _NavTile(
                  icon: Icons.bedtime_outlined,
                  title: l10n.quietHours,
                  onTap: () => context.push('/notifications/settings'),
                ),
              ],
            ),
            _Section(
              title: l10n.privacy,
              children: [
                _SwitchTile(
                  icon: Icons.public_rounded,
                  title: l10n.publicProfile,
                  value: advanced.privacy.publicProfile,
                  onChanged: advancedController.setPublicProfile,
                ),
                _SwitchTile(
                  icon: Icons.numbers_rounded,
                  title: l10n.showJapCount,
                  value: advanced.privacy.showJapCount,
                  onChanged: advancedController.setShowJapCount,
                ),
                _SwitchTile(
                  icon: Icons.leaderboard_outlined,
                  title: l10n.showLeaderboardRank,
                  value: advanced.privacy.showLeaderboardRank,
                  onChanged: advancedController.setShowLeaderboardRank,
                ),
                _SwitchTile(
                  icon: Icons.visibility_off_outlined,
                  title: l10n.anonymousContribution,
                  value: advanced.privacy.anonymousContribution,
                  onChanged: advancedController.setAnonymousContribution,
                ),
                _SwitchTile(
                  icon: Icons.group_outlined,
                  title: l10n.workspaceVisibility,
                  value: advanced.privacy.workspaceVisibility,
                  onChanged: advancedController.setWorkspaceVisibility,
                ),
                _SwitchTile(
                  icon: Icons.online_prediction_rounded,
                  title: l10n.activityStatus,
                  value: advanced.privacy.activityStatus,
                  onChanged: advancedController.setActivityStatus,
                ),
              ],
            ),
            _Section(
              title: l10n.data,
              children: [
                _InfoTile(
                  icon: Icons.storage_rounded,
                  title: l10n.localDataStatus,
                  value: l10n.preserved,
                ),
                _InfoTile(
                  icon: Icons.sync_rounded,
                  title: l10n.syncStatus,
                  value: _syncLabel(l10n, advanced.syncStatus),
                ),
                _InfoTile(
                  icon: Icons.cloud_sync_rounded,
                  title: 'Supabase HYBRID',
                  value: supabaseStatus.when(
                    data: _supabaseLabel,
                    error: (_, _) => 'Check failed',
                    loading: () => 'Checking…',
                  ),
                ),
                _InfoTile(
                  icon: Icons.schedule_rounded,
                  title: l10n.lastSync,
                  value: advanced.lastSyncAt == null
                      ? l10n.never
                      : _shortDate(advanced.lastSyncAt!),
                ),
                if (backend.mode != BackendMode.local || sync.hasPendingWork)
                  _ActionTile(
                    icon: Icons.refresh_rounded,
                    title: l10n.retry,
                    onTap: advancedController.retrySync,
                  ),
                _ActionTile(
                  icon: Icons.ios_share_rounded,
                  title: l10n.exportData,
                  onTap: () => _exportData(context, ref),
                ),
                _ActionTile(
                  icon: Icons.cached_rounded,
                  title: l10n.clearCache,
                  onTap: () => _confirmAction(
                    context: context,
                    title: l10n.clearCache,
                    message: l10n.clearCacheQuestion,
                    action: advancedController.clearLocalCache,
                  ),
                ),
                _ActionTile(
                  icon: Icons.restart_alt_rounded,
                  title: l10n.resetPreferences,
                  onTap: () => _confirmAction(
                    context: context,
                    title: l10n.resetPreferences,
                    message: l10n.resetPreferencesQuestion,
                    action: advancedController.resetAppPreferences,
                  ),
                ),
              ],
            ),
            _Section(
              title: l10n.security,
              children: [
                _SwitchTile(
                  icon: Icons.phonelink_lock_rounded,
                  title: l10n.appLock,
                  value: advanced.appLock,
                  onChanged: advancedController.setAppLock,
                ),
                _SwitchTile(
                  icon: Icons.fingerprint_rounded,
                  title: l10n.biometricReady,
                  value: advanced.biometricReady,
                  onChanged: advancedController.setBiometricReady,
                ),
                _InfoTile(
                  icon: Icons.devices_other_rounded,
                  title: l10n.connectedDevices,
                  value:
                      ref.watch(authControllerProvider).session.isAuthenticated
                      ? '1'
                      : '0',
                ),
                if (ref
                        .watch(authControllerProvider)
                        .session
                        .user
                        ?.isSuperAdmin ??
                    false)
                  _NavTile(
                    icon: Icons.admin_panel_settings_rounded,
                    title: l10n.platformAdmin,
                    onTap: () => context.push('/admin/platform'),
                  ),
              ],
            ),
            _Section(
              title: l10n.about,
              children: [
                _InfoTile(
                  icon: Icons.spa_rounded,
                  title: l10n.appName,
                  value: 'DigiMala',
                ),
                _InfoTile(
                  icon: Icons.info_outline_rounded,
                  title: l10n.appVersion,
                  value: '1.0.0',
                ),
                _NavTile(
                  icon: Icons.privacy_tip_outlined,
                  title: l10n.privacy,
                  onTap: () => context.push('/auth/privacy'),
                ),
                _NavTile(
                  icon: Icons.description_outlined,
                  title: l10n.terms,
                  onTap: () => context.push('/auth/terms'),
                ),
                _ActionTile(
                  icon: Icons.help_outline_rounded,
                  title: l10n.help,
                  onTap: () => _showInfoDialog(
                    context,
                    title: l10n.help,
                    body:
                        '• Tap or swipe up on Mala to count beads.\n'
                        '• Use Workspace 16-digit code to join or invite members.\n'
                        '• Pull down on Home to sync with Supabase.',
                  ),
                ),
                _ActionTile(
                  icon: Icons.feedback_outlined,
                  title: l10n.feedback,
                  onTap: () => _showInfoDialog(
                    context,
                    title: l10n.feedback,
                    body:
                        'DigiMala v1.0.0\nShare feedback with your Mandir/Sanstha admin or community.',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _fontSizeLabel(AppLocalizations l10n, AppFontSize value) =>
      switch (value) {
        AppFontSize.small => l10n.small,
        AppFontSize.normal => l10n.normal,
        AppFontSize.large => l10n.large,
        AppFontSize.extraLarge => l10n.extraLarge,
      };

  String _syncLabel(AppLocalizations l10n, DataSyncStatus value) =>
      switch (value) {
        DataSyncStatus.localOnly => l10n.localOnly,
        DataSyncStatus.synced => l10n.synced,
        DataSyncStatus.syncing => l10n.syncing,
        DataSyncStatus.offline => l10n.offline,
        DataSyncStatus.error => l10n.error,
      };

  String _supabaseLabel(SupabaseConnectionStatus status) {
    final suffix = status.statusCode == null ? '' : ' (${status.statusCode})';
    return '${status.message}$suffix';
  }

  String _notificationLabel(
    AppLocalizations l10n,
    NotificationCategory category,
  ) => switch (category) {
    NotificationCategory.dailyJap => l10n.dailyJapReminder,
    NotificationCategory.dailyGoal => l10n.goalReminder,
    NotificationCategory.streak => l10n.streakReminder,
    NotificationCategory.event => l10n.eventReminder,
    NotificationCategory.workspaceUpdates => l10n.workspaceUpdates,
    NotificationCategory.joinApproval => l10n.joinApproval,
    NotificationCategory.campaignUpdates => l10n.campaignUpdates,
    NotificationCategory.announcements => l10n.announcements,
  };

  IconData _notificationIcon(NotificationCategory category) =>
      switch (category) {
        NotificationCategory.dailyJap => Icons.self_improvement_rounded,
        NotificationCategory.dailyGoal => Icons.flag_outlined,
        NotificationCategory.streak => Icons.local_fire_department_outlined,
        NotificationCategory.event => Icons.event_available_outlined,
        NotificationCategory.workspaceUpdates => Icons.groups_outlined,
        NotificationCategory.joinApproval => Icons.how_to_reg_outlined,
        NotificationCategory.campaignUpdates => Icons.campaign_outlined,
        NotificationCategory.announcements =>
          Icons.notifications_active_outlined,
      };

  String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

  void _showPlaceholder(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmAction({
    required BuildContext context,
    required String title,
    required String message,
    required Future<void> Function() action,
  }) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true) await action();
  }

  Future<void> _showChangePassword(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final session = ref.read(authControllerProvider).session;
    if (!session.isAuthenticated) {
      _showPlaceholder(context, l10n.loginRequired);
      return;
    }
    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.changePassword),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: InputDecoration(labelText: l10n.newPassword),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: InputDecoration(labelText: l10n.confirmPassword),
              ),
              if (error != null) ...[
                const SizedBox(height: 8),
                Text(
                  error!,
                  style: TextStyle(
                    color: Theme.of(dialogContext).colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () async {
                if (!AuthValidators.isStrongPassword(passCtrl.text)) {
                  setDialogState(() => error = l10n.weakPassword);
                  return;
                }
                if (passCtrl.text != confirmCtrl.text) {
                  setDialogState(() => error = l10n.passwordMismatch);
                  return;
                }
                final ok = await ref
                    .read(authControllerProvider.notifier)
                    .updatePassword(passCtrl.text);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, ok);
                }
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
    passCtrl.dispose();
    confirmCtrl.dispose();
    if (saved == true && context.mounted) {
      _showPlaceholder(context, l10n.passwordSaved);
    }
  }

  Future<void> _exportData(BuildContext context, WidgetRef ref) async {
    final history = ref.read(japHistoryControllerProvider);
    final workspaces = ref.read(workspaceControllerProvider).workspaces;
    final user = ref.read(authControllerProvider).session.user;
    final payload = const JsonEncoder.withIndent('  ').convert({
      'app': 'DigiMala',
      'exportedAt': DateTime.now().toIso8601String(),
      'user': user?.toJson(),
      'dailyTarget': history.dailyTarget,
      'sessionsCount': history.entries.length,
      'sessions': [for (final e in history.entries.take(100)) e.toJson()],
      'workspaces': [
        for (final w in workspaces)
          {'id': w.id, 'name': w.name, 'code': w.code},
      ],
    });
    await WorkspaceShareService.shareText(payload);
  }

  Future<void> _showInfoDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(context.l10n.confirm),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccount),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: l10n.typeDelete),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, controller.text.trim() == 'DELETE'),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    controller.dispose();
    if (confirmed == true && context.mounted) {
      await ref.read(authControllerProvider.notifier).signOut();
      await ref
          .read(syncControllerProvider.notifier)
          .clearReconstructableCache();
      if (context.mounted) context.go('/auth');
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        Card(
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i != children.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? Theme.of(context).colorScheme.error : null;
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: color == null ? null : TextStyle(color: color)),
      onTap: onTap,
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) =>
      ListTile(leading: Icon(icon), title: Text(title), trailing: Text(value));
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    secondary: Icon(icon),
    title: Text(title),
    value: value,
    onChanged: onChanged,
  );
}

class _ChoiceTile<T> extends StatelessWidget {
  const _ChoiceTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.values,
    required this.labelFor,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final T value;
  final List<T> values;
  final String Function(T value) labelFor;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: DropdownButton<T>(
      value: value,
      underline: const SizedBox.shrink(),
      items: [
        for (final item in values)
          DropdownMenuItem(value: item, child: Text(labelFor(item))),
      ],
      onChanged: (value) {
        if (value != null) onChanged(value);
      },
    ),
  );
}
