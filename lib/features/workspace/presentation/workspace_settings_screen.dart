import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/localization_extensions.dart';
import '../../community/domain/community_models.dart';
import '../../community/presentation/widgets/community_widgets.dart';
import '../../community/providers/community_controller.dart';
import '../domain/workspace_models.dart';
import '../providers/workspace_controller.dart';
import '../providers/workspace_dashboard_controller.dart';
import '../services/workspace_image_service.dart';
import '../services/workspace_permission_service.dart';
import '../services/workspace_share_service.dart';
import 'our_dashboard_view.dart';
import 'widgets/campaign_widgets.dart';

class WorkspaceSettingsScreen extends ConsumerStatefulWidget {
  const WorkspaceSettingsScreen({required this.workspaceId, super.key});
  final String workspaceId;

  @override
  ConsumerState<WorkspaceSettingsScreen> createState() =>
      _WorkspaceSettingsScreenState();
}

class _WorkspaceSettingsScreenState
    extends ConsumerState<WorkspaceSettingsScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _address = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _website = TextEditingController();
  var _loaded = false;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _address.dispose();
    _mobile.dispose();
    _email.dispose();
    _website.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final workspace = ref
        .watch(workspaceControllerProvider)
        .byId(widget.workspaceId);
    if (workspace == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(context.l10n.workspaceUnavailable)),
      );
    }
    // Workspace settings write directly through WorkspaceController with no
    // permission check of its own, so this screen is the enforcement point:
    // only the owner may open it, matching manageWorkspaceSettings being an
    // owner-only permission. Admin/Moderator/Member are refused here even if
    // they reach the route directly.
    final access = ref.watch(workspaceAccessProvider(widget.workspaceId));
    if (!access.canManageSettings) {
      return Scaffold(
        appBar: AppBar(title: Text(context.l10n.workspaceSettings)),
        body: Center(child: Text(context.l10n.notAllowed)),
      );
    }
    final dashboardSettings = ref
        .watch(workspaceDashboardControllerProvider)
        .settingsFor(workspace.id);
    if (!_loaded) {
      _loaded = true;
      _name.text = workspace.name;
      _description.text = workspace.description ?? '';
      _address.text = workspace.address ?? '';
      _mobile.text = workspace.contactMobile ?? '';
      _email.text = workspace.email ?? '';
      _website.text = workspace.website ?? '';
    }
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.workspaceSettings),
        actions: [
          TextButton(onPressed: () => _save(workspace), child: Text(l10n.save)),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
          children: [
            _heading(l10n.general),
            TextField(
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.workspaceName,
                prefixIcon: const Icon(Icons.account_tree_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _description,
              maxLength: 250,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.description,
                prefixIcon: const Icon(Icons.notes_rounded),
              ),
            ),
            const SizedBox(height: 14),
            _heading(l10n.images),
            Row(
              children: [
                Expanded(
                  child: _ImageSetting(
                    label: l10n.logo,
                    path: workspace.logoPath,
                    onTap: () => _pickImage(workspace, 'logo'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ImageSetting(
                    label: l10n.coverImage,
                    path: workspace.coverImagePath,
                    onTap: () => _pickImage(workspace, 'cover'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ImageSetting(
                    label: l10n.entranceImage,
                    path: workspace.entranceImagePath,
                    onTap: () => _pickImage(workspace, 'entrance'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _heading(l10n.contact),
            TextField(
              controller: _address,
              decoration: InputDecoration(
                labelText: l10n.address,
                prefixIcon: const Icon(Icons.location_on_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _mobile,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: l10n.contact,
                prefixIcon: const Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _email,
              decoration: InputDecoration(
                labelText: l10n.emailOptional,
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _website,
              decoration: InputDecoration(
                labelText: l10n.website,
                prefixIcon: const Icon(Icons.language_rounded),
              ),
            ),
            const SizedBox(height: 14),
            _heading(l10n.joiningSettings),
            DropdownButtonFormField<WorkspaceJoiningMode>(
              initialValue: workspace.joiningMode,
              decoration: InputDecoration(labelText: l10n.joiningSettings),
              items: [
                DropdownMenuItem(
                  value: WorkspaceJoiningMode.autoEntry,
                  child: Text(l10n.autoEntry),
                ),
                DropdownMenuItem(
                  value: WorkspaceJoiningMode.adminApproval,
                  child: Text(l10n.adminApproval),
                ),
                DropdownMenuItem(
                  value: WorkspaceJoiningMode.inviteOnly,
                  child: Text(l10n.inviteOnly),
                ),
              ],
              onChanged: (value) {
                if (value != null) {
                  _update(workspace.copyWith(joiningMode: value));
                }
              },
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.codeJoining),
              value: workspace.allowCodeJoin,
              onChanged: (value) =>
                  _update(workspace.copyWith(allowCodeJoin: value)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.qrJoining),
              value: workspace.allowQrJoin,
              onChanged: (value) =>
                  _update(workspace.copyWith(allowQrJoin: value)),
            ),
            _heading(l10n.visibility),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showMemberCount),
              value: workspace.showMemberCount,
              onChanged: (value) =>
                  _update(workspace.copyWith(showMemberCount: value)),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showJapPublicly),
              value: workspace.showJapCount,
              onChanged: (value) =>
                  _update(workspace.copyWith(showJapCount: value)),
            ),
            _heading(l10n.groupProgress),
            Card(
              child: ListTile(
                leading: const Icon(Icons.flag_rounded),
                title: Text(l10n.groupTargetLabel),
                subtitle: Text(formatCount(dashboardSettings.japTarget)),
                trailing: const Icon(Icons.edit_rounded),
                onTap: () async {
                  final value = await showTargetSheet(
                    context,
                    dashboardSettings.japTarget,
                  );
                  if (value != null) {
                    ref
                        .read(workspaceDashboardControllerProvider.notifier)
                        .setTarget(workspace.id, value);
                  }
                },
              ),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showLeaderboard),
              value: dashboardSettings.showLeaderboard,
              onChanged: (value) => ref
                  .read(workspaceDashboardControllerProvider.notifier)
                  .setPrivacy(workspace.id, showLeaderboard: value),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.allowAnonymous),
              value: dashboardSettings.allowAnonymous,
              onChanged: (value) => ref
                  .read(workspaceDashboardControllerProvider.notifier)
                  .setPrivacy(workspace.id, allowAnonymous: value),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showMemberNames),
              value: dashboardSettings.showMemberNames,
              onChanged: (value) => ref
                  .read(workspaceDashboardControllerProvider.notifier)
                  .setPrivacy(workspace.id, showMemberNames: value),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.showExactCount),
              value: dashboardSettings.showExactJapCount,
              onChanged: (value) => ref
                  .read(workspaceDashboardControllerProvider.notifier)
                  .setPrivacy(workspace.id, showExactJapCount: value),
            ),
            _heading(l10n.communitySettings),
            _CommunitySettingsSection(workspaceId: workspace.id),
            _heading(l10n.workspaceCode),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    SelectableText(
                      workspace.formattedCode,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    Wrap(
                      spacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        IconButton(
                          tooltip: l10n.copyCode,
                          onPressed: () => Clipboard.setData(
                            ClipboardData(text: workspace.code),
                          ),
                          icon: const Icon(Icons.copy_rounded),
                        ),
                        IconButton(
                          tooltip: l10n.share,
                          onPressed: () =>
                              WorkspaceShareService.share(workspace),
                          icon: const Icon(Icons.share_rounded),
                        ),
                        IconButton(
                          tooltip: l10n.qrCode,
                          onPressed: () => _message(l10n.availableJoinPhase),
                          icon: const Icon(Icons.qr_code_rounded),
                        ),
                        IconButton(
                          tooltip: l10n.regenerate,
                          onPressed: () => _regenerate(workspace),
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
              onPressed: () => _delete(workspace),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(l10n.deleteWorkspace),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heading(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(label, style: Theme.of(context).textTheme.titleMedium),
  );

  void _save(SpiritualWorkspace workspace) {
    if (_name.text.trim().isEmpty) {
      _message(context.l10n.requiredFields);
      return;
    }
    _update(
      workspace.copyWith(
        name: _name.text.trim(),
        description: _description.text.trim(),
        address: _address.text.trim(),
        contactMobile: _mobile.text.trim(),
        email: _email.text.trim(),
        website: _website.text.trim(),
      ),
    );
    _message(context.l10n.saved);
  }

  void _update(SpiritualWorkspace workspace) =>
      ref.read(workspaceControllerProvider.notifier).updateWorkspace(workspace);

  Future<void> _pickImage(SpiritualWorkspace workspace, String slot) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(context.l10n.gallery),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(context.l10n.camera),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final path = await ref
        .read(workspaceImageServiceProvider)
        .pick(source, slot);
    if (path == null || !mounted) {
      if (mounted) _message(context.l10n.imageUnavailable);
      return;
    }
    _update(switch (slot) {
      'logo' => workspace.copyWith(logoPath: path),
      'cover' => workspace.copyWith(coverImagePath: path),
      _ => workspace.copyWith(entranceImagePath: path),
    });
  }

  Future<void> _regenerate(SpiritualWorkspace workspace) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.generateNewCodeQuestion),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.generate),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      ref
          .read(workspaceControllerProvider.notifier)
          .regenerateCode(workspace.id);
    }
  }

  Future<void> _delete(SpiritualWorkspace workspace) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.deleteWorkspace),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: workspace.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              context,
              controller.text.trim() == workspace.name,
            ),
            child: Text(context.l10n.delete),
          ),
        ],
      ),
    );
    controller.dispose();
    if (confirmed == true && mounted) {
      ref
          .read(workspaceControllerProvider.notifier)
          .deleteWorkspace(workspace.id);
      context.go('/home');
    }
  }

  void _message(String value) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(value)));
}

class _ImageSetting extends StatelessWidget {
  const _ImageSetting({
    required this.label,
    required this.path,
    required this.onTap,
  });
  final String label;
  final String? path;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final exists = path != null && File(path!).existsSync();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          image: exists
              ? DecorationImage(
                  image: FileImage(File(path!)),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        alignment: Alignment.center,
        child: exists
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.add_photo_alternate_outlined),
                  Text(label, textAlign: TextAlign.center),
                ],
              ),
      ),
    );
  }
}

/// Owner-only community configuration. Disabling community does not delete
/// existing posts — it only hides the tab's content from normal members.
class _CommunitySettingsSection extends ConsumerWidget {
  const _CommunitySettingsSection({required this.workspaceId});

  final String workspaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final access = ref.watch(workspaceAccessProvider(workspaceId));
    final settings = ref
        .watch(communityControllerProvider)
        .settingsFor(workspaceId);
    final controller = ref.read(communityControllerProvider.notifier);

    void update({
      bool? communityEnabled,
      bool? membersCanPost,
      PostApprovalMode? postApproval,
      bool? commentsEnabled,
      bool? prayerRequestsEnabled,
      bool? showRoleBadges,
    }) {
      final result = controller.updateSettings(
        workspaceId,
        actor: access,
        communityEnabled: communityEnabled,
        membersCanPost: membersCanPost,
        postApproval: postApproval,
        commentsEnabled: commentsEnabled,
        prayerRequestsEnabled: prayerRequestsEnabled,
        showRoleBadges: showRoleBadges,
      );
      if (result.isDenied) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.notAllowed)));
      }
    }

    return Column(
      children: [
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.communityEnabled),
          value: settings.communityEnabled,
          onChanged: access.canManageSettings
              ? (value) => update(communityEnabled: value)
              : null,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.membersCanPost),
          value: settings.membersCanPost,
          onChanged: access.canManageSettings
              ? (value) => update(membersCanPost: value)
              : null,
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.postApproval),
          subtitle: Text(postApprovalLabel(l10n, settings.postApproval)),
          trailing: access.canManageSettings
              ? const Icon(Icons.chevron_right_rounded)
              : null,
          onTap: access.canManageSettings
              ? () => _pickApproval(context, settings.postApproval, (mode) {
                  update(postApproval: mode);
                })
              : null,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.commentsEnabled),
          value: settings.commentsEnabled,
          onChanged: access.canManageSettings
              ? (value) => update(commentsEnabled: value)
              : null,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.prayerEnabled),
          value: settings.prayerRequestsEnabled,
          onChanged: access.canManageSettings
              ? (value) => update(prayerRequestsEnabled: value)
              : null,
        ),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.showRoleBadges),
          value: settings.showRoleBadges,
          onChanged: access.canManageSettings
              ? (value) => update(showRoleBadges: value)
              : null,
        ),
      ],
    );
  }

  Future<void> _pickApproval(
    BuildContext context,
    PostApprovalMode current,
    ValueChanged<PostApprovalMode> onSelected,
  ) async {
    final l10n = context.l10n;
    final selected = await showModalBottomSheet<PostApprovalMode>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.postApproval,
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            for (final mode in PostApprovalMode.values)
              ListTile(
                title: Text(postApprovalLabel(l10n, mode)),
                trailing: mode == current
                    ? const Icon(Icons.check_circle_rounded)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(mode),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (selected != null) onSelected(selected);
  }
}
