import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../../workspace/services/workspace_image_service.dart';
import '../domain/community_models.dart';
import '../providers/community_controller.dart';
import 'widgets/community_widgets.dart';

/// Compact create-post sheet covering every local post type in one screen —
/// the task caps this feature at a handful of fields, so a wizard would be
/// overkill.
Future<void> showCreatePostSheet(
  BuildContext context,
  WidgetRef ref, {
  required String workspaceId,
  required String authorName,
  PostType initialType = PostType.text,
}) async {
  final access = ref.read(workspaceAccessProvider(workspaceId));
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetContext) => _CreatePostSheet(
      workspaceId: workspaceId,
      authorName: authorName,
      access: access,
      initialType: initialType,
    ),
  );
}

class _CreatePostSheet extends ConsumerStatefulWidget {
  const _CreatePostSheet({
    required this.workspaceId,
    required this.authorName,
    required this.access,
    required this.initialType,
  });

  final String workspaceId;
  final String authorName;
  final WorkspaceAccess access;
  final PostType initialType;

  @override
  ConsumerState<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends ConsumerState<_CreatePostSheet> {
  final _textController = TextEditingController();
  late PostType _type = widget.initialType;
  String? _imagePath;
  var _commentsEnabled = true;
  var _pinned = false;
  var _important = false;
  var _busy = false;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  List<PostType> get _availableTypes {
    final settings = ref
        .read(communityControllerProvider)
        .settingsFor(widget.workspaceId);
    return [
      if (widget.access.canCreateAnnouncements) PostType.announcement,
      PostType.text,
      PostType.photo,
      PostType.quote,
      if (settings.prayerRequestsEnabled) PostType.prayer,
      PostType.event,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final types = _availableTypes;
    final canHighlight =
        _type == PostType.announcement && widget.access.canCreateAnnouncements;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.createPost,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in types)
                  ChoiceChip(
                    avatar: Icon(postTypeIcon(type), size: 16),
                    label: Text(postTypeLabel(l10n, type)),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _textController,
              maxLength: postTextLimit,
              maxLines: 5,
              minLines: 3,
              decoration: InputDecoration(
                hintText: l10n.writeSomething,
                border: const OutlineInputBorder(),
              ),
            ),
            if (_imagePath != null && File(_imagePath!).existsSync())
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: Image.file(File(_imagePath!), fit: BoxFit.cover),
                      ),
                    ),
                    Positioned(
                      top: 4,
                      right: 4,
                      child: IconButton.filledTonal(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() => _imagePath = null),
                      ),
                    ),
                  ],
                ),
              )
            else
              OutlinedButton.icon(
                onPressed: _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: Text(l10n.gallery),
              ),
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.commentsEnabled),
              value: _commentsEnabled,
              onChanged: (value) => setState(() => _commentsEnabled = value),
            ),
            if (canHighlight) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.pinLabel),
                value: _pinned,
                onChanged: (value) => setState(() => _pinned = value),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.importantLabel),
                value: _important,
                onChanged: (value) => setState(() => _important = value),
              ),
            ],
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(l10n.createPost),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final path = await ref
        .read(workspaceImageServiceProvider)
        .pick(ImageSource.gallery, 'post');
    if (path != null && mounted) setState(() => _imagePath = path);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() => _busy = true);
    final result = ref
        .read(communityControllerProvider.notifier)
        .createPost(
          workspaceId: widget.workspaceId,
          actor: widget.access,
          authorName: widget.authorName,
          type: _type,
          text: _textController.text,
          imagePath: _imagePath,
          commentsEnabled: _commentsEnabled,
          pinned: _pinned,
          important: _important,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!result.isAllowed) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.notAllowed)));
      return;
    }
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.isPending ? l10n.awaitingApproval : l10n.postPublished,
        ),
      ),
    );
  }
}
