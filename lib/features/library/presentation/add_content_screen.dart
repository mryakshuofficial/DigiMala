import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/localization_extensions.dart';
import '../../workspace/services/workspace_image_service.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/library_models.dart';
import '../providers/library_controller.dart';
import '../services/library_audio_player.dart';
import '../services/library_file_service.dart';
import 'widgets/library_widgets.dart';

/// Compact Add/Edit Content form for workspace-owned library items. Fields
/// shown depend on the chosen category. A local audio recording may be
/// attached to any category except Video, which carries its own link.
class AddContentScreen extends ConsumerStatefulWidget {
  const AddContentScreen({
    required this.workspaceId,
    this.contentId,
    super.key,
  });

  final String workspaceId;
  final String? contentId;

  @override
  ConsumerState<AddContentScreen> createState() => _AddContentScreenState();
}

class _AddContentScreenState extends ConsumerState<AddContentScreen> {
  final _titleController = TextEditingController();
  final _topicController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _textController = TextEditingController();
  final _videoController = TextEditingController();
  final _speakerController = TextEditingController();
  final _sourceController = TextEditingController();

  var _category = ContentCategory.quote;
  var _language = ContentLanguage.english;
  String? _imagePath;
  String? _audioPath;
  int? _durationSeconds;
  var _loaded = false;
  var _saving = false;
  var _pickingAudio = false;

  @override
  void dispose() {
    _titleController.dispose();
    _topicController.dispose();
    _descriptionController.dispose();
    _textController.dispose();
    _videoController.dispose();
    _speakerController.dispose();
    _sourceController.dispose();
    super.dispose();
  }

  void _loadExisting() {
    if (_loaded) return;
    _loaded = true;
    final content = widget.contentId == null
        ? null
        : ref.read(libraryControllerProvider).contentById(widget.contentId!);
    if (content == null) return;
    _titleController.text = content.title;
    _topicController.text = content.deityOrTopic ?? '';
    _descriptionController.text = content.shortDescription ?? '';
    _textController.text = content.textContent ?? '';
    _videoController.text = content.videoUrl ?? '';
    _speakerController.text = content.speakerName ?? '';
    _sourceController.text = content.sourceName ?? '';
    _category = content.category;
    _language = content.language;
    _imagePath = content.imagePath;
    _audioPath = content.audioPath;
    _durationSeconds = content.durationSeconds;
  }

  bool get _canSave => _titleController.text.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final access = ref.watch(workspaceAccessProvider(widget.workspaceId));
    if (!access.can(WorkspacePermission.manageLibrary)) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.notAllowed)),
      );
    }
    _loadExisting();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.contentId == null ? l10n.addContent : l10n.editContent,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          children: [
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                labelText: l10n.title,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in ContentCategory.values)
                  ChoiceChip(
                    avatar: Icon(contentCategoryIcon(category), size: 16),
                    label: Text(contentCategoryLabel(l10n, category)),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final language in ContentLanguage.values)
                  ChoiceChip(
                    label: Text(contentLanguageLabel(l10n, language)),
                    selected: _language == language,
                    onSelected: (_) => setState(() => _language = language),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _topicController,
              decoration: InputDecoration(
                labelText: l10n.deityTopic,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              maxLength: 150,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.description,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            if (_category == ContentCategory.video)
              TextField(
                controller: _videoController,
                decoration: InputDecoration(
                  labelText: l10n.videoLabel,
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.link_rounded),
                ),
              )
            else ...[
              if (_category != ContentCategory.audio)
                TextField(
                  controller: _textController,
                  maxLines: 6,
                  minLines: 3,
                  decoration: InputDecoration(
                    labelText: l10n.textContentLabel,
                    border: const OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
              const SizedBox(height: 12),
              _AudioAttachSection(
                audioPath: _audioPath,
                durationSeconds: _durationSeconds,
                busy: _pickingAudio,
                onPick: _pickAudio,
                onRemove: () => setState(() {
                  _audioPath = null;
                  _durationSeconds = null;
                }),
              ),
              if (_audioPath != null) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _speakerController,
                  decoration: InputDecoration(
                    labelText: l10n.speakerLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _sourceController,
                  decoration: InputDecoration(
                    labelText: l10n.sourceCreditLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
              ],
            ],
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.image_outlined),
              label: Text(l10n.gallery),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _canSave && !_saving ? _save : null,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final path = await ref
        .read(workspaceImageServiceProvider)
        .pick(ImageSource.gallery, 'library');
    if (path != null && mounted) setState(() => _imagePath = path);
  }

  Future<void> _pickAudio() async {
    if (_pickingAudio) return;
    setState(() => _pickingAudio = true);
    final path = await ref.read(libraryFileServiceProvider).pickAudio();
    if (path == null) {
      if (mounted) setState(() => _pickingAudio = false);
      return;
    }
    final duration = await ref
        .read(libraryAudioPlayerProvider.notifier)
        .probeDuration(path);
    if (!mounted) return;
    setState(() {
      _audioPath = path;
      _durationSeconds = duration?.inSeconds;
      _pickingAudio = false;
    });
  }

  Future<void> _save() async {
    if (_saving || !_canSave) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final access = ref.read(workspaceAccessProvider(widget.workspaceId));
    setState(() => _saving = true);

    final input = ContentDraftInput(
      title: _titleController.text,
      category: _category,
      language: _language,
      deityOrTopic: _topicController.text,
      shortDescription: _descriptionController.text,
      textContent: _textController.text,
      imagePath: _imagePath,
      audioPath: _audioPath,
      durationSeconds: _durationSeconds,
      speakerName: _speakerController.text,
      sourceName: _sourceController.text,
      videoUrl: _videoController.text.trim().isEmpty
          ? null
          : _videoController.text.trim(),
    );
    final controller = ref.read(libraryControllerProvider.notifier);
    final result = widget.contentId == null
        ? controller.addWorkspaceContent(
            input,
            workspaceId: widget.workspaceId,
            actor: access,
          )
        : controller.editWorkspaceContent(
            widget.contentId!,
            input,
            actor: access,
          );
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.isDenied) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.notAllowed)));
      return;
    }
    messenger.showSnackBar(SnackBar(content: Text(l10n.saved)));
    navigator.pop();
  }
}

class _AudioAttachSection extends StatelessWidget {
  const _AudioAttachSection({
    required this.audioPath,
    required this.durationSeconds,
    required this.busy,
    required this.onPick,
    required this.onRemove,
  });

  final String? audioPath;
  final int? durationSeconds;
  final bool busy;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (audioPath == null) {
      return OutlinedButton.icon(
        onPressed: busy ? null : onPick,
        icon: busy
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.audiotrack_outlined),
        label: Text(l10n.attachAudio),
      );
    }
    final duration = durationSeconds == null
        ? null
        : Duration(seconds: durationSeconds!);
    return Card(
      child: ListTile(
        leading: const Icon(Icons.audiotrack_rounded),
        title: Text(l10n.audioAttached),
        subtitle: duration == null ? null : Text(_formatDuration(duration)),
        trailing: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: onRemove,
        ),
      ),
    );
  }
}

String _formatDuration(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
