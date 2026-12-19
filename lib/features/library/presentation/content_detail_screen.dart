import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/localization_extensions.dart';
import '../../mala/domain/jap_models.dart';
import '../../mala/providers/mala_controller.dart';
import '../../workspace/presentation/widgets/membership_widgets.dart';
import '../domain/library_models.dart';
import '../providers/library_controller.dart';
import '../services/library_audio_player.dart';
import 'widgets/library_widgets.dart';

class ContentDetailScreen extends ConsumerStatefulWidget {
  const ContentDetailScreen({required this.contentId, super.key});

  final String contentId;

  @override
  ConsumerState<ContentDetailScreen> createState() =>
      _ContentDetailScreenState();
}

class _ContentDetailScreenState extends ConsumerState<ContentDetailScreen> {
  var _viewed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final content = ref.watch(
      libraryControllerProvider.select(
        (state) => state.contentById(widget.contentId),
      ),
    );
    if (content == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.noContent)),
      );
    }
    if (!_viewed) {
      _viewed = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(libraryControllerProvider.notifier).recordView(content.id);
      });
    }
    final saved = ref.watch(
      libraryControllerProvider.select((state) => state.isSaved(content.id)),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(content.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: saved ? l10n.removeSaved : l10n.save,
            icon: Icon(
              saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            ),
            onPressed: () => ref
                .read(libraryControllerProvider.notifier)
                .toggleSaved(content.id),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              children: [
                StatusChip(label: contentCategoryLabel(l10n, content.category)),
                const SizedBox(width: 6),
                StatusChip(label: contentLanguageLabel(l10n, content.language)),
                const SizedBox(width: 6),
                StatusChip(
                  label: content.isWorkspaceContent
                      ? l10n.workspaceLibrary
                      : l10n.digimalaLibrary,
                  tone: content.isWorkspaceContent
                      ? StatusTone.neutral
                      : StatusTone.positive,
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (content.deityOrTopic != null)
              Text(
                content.deityOrTopic!,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            if (content.shortDescription != null) ...[
              const SizedBox(height: 6),
              Text(content.shortDescription!),
            ],
            const SizedBox(height: 14),
            // Mantra text is always visible even when a recording is
            // attached — the two are complementary, not alternatives.
            if (content.category == ContentCategory.mantra &&
                content.textContent != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Text(
                      content.textContent!,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                ),
              ),
            if (content.audioPath != null) ...[
              const SizedBox(height: 10),
              _LibraryAudioCard(content: content),
            ] else if (content.category == ContentCategory.audio) ...[
              const SizedBox(height: 10),
              _MissingAudioCard(),
            ],
            if (content.category == ContentCategory.video) ...[
              const SizedBox(height: 10),
              _VideoCard(content: content),
            ] else if (content.isTextReading) ...[
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(l10n.read),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.push('/library/${content.id}/read'),
                ),
              ),
            ] else if (content.category != ContentCategory.mantra &&
                content.category != ContentCategory.audio &&
                content.textContent != null) ...[
              const SizedBox(height: 10),
              Text(content.textContent!),
            ],
            const SizedBox(height: 16),
            if (content.canStartJap)
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => _startJap(context, content),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l10n.startJap),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _startJap(BuildContext context, SpiritualContent content) {
    final voiceLanguage = switch (content.language) {
      ContentLanguage.gujarati => VoiceLanguage.gujarati,
      ContentLanguage.english => VoiceLanguage.english,
      _ => VoiceLanguage.hindi,
    };
    // A temporary session, not saved as a custom jap unless the member
    // explicitly does so from the Mala screen — matches the existing
    // "start from history" behaviour used elsewhere in the app. This is
    // per-bead TTS, entirely separate from the recorded Library audio above.
    final jap = JapDefinition(
      id: 'library_${content.id}',
      name: content.title,
      mantraText: content.textContent!,
      beadTarget: 108,
      voiceLanguage: voiceLanguage,
      isCustom: true,
    );
    ref.read(malaControllerProvider.notifier).startFromHistory(jap);
    context.go('/mala');
  }
}

/// Real playback for a recorded Library audio track. Only one Library audio
/// plays at a time, enforced by [LibraryAudioPlayerController].
class _LibraryAudioCard extends ConsumerWidget {
  const _LibraryAudioCard({required this.content});

  final SpiritualContent content;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final audioState = ref.watch(libraryAudioPlayerProvider);
    final controller = ref.read(libraryAudioPlayerProvider.notifier);
    final isActive = audioState.isActiveFor(content.id);
    final isPlaying = isActive && audioState.isPlaying;
    final isLoading = isActive && audioState.isLoading;
    final hasError = isActive && audioState.error;
    final position = isActive ? audioState.position : Duration.zero;
    final duration = isActive && audioState.duration > Duration.zero
        ? audioState.duration
        : Duration(seconds: content.durationSeconds ?? 0);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: isLoading
                      ? null
                      : () => _toggle(controller, isActive, isPlaying),
                  icon: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                        ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        content.speakerName ?? l10n.audioLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall,
                      ),
                      if (content.sourceName != null)
                        Text(
                          content.sourceName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (hasError)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.audioUnavailable,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              )
            else ...[
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                ),
                child: Slider(
                  value: duration.inMilliseconds <= 0
                      ? 0
                      : position.inMilliseconds
                            .clamp(0, duration.inMilliseconds)
                            .toDouble(),
                  max: duration.inMilliseconds <= 0
                      ? 1
                      : duration.inMilliseconds.toDouble(),
                  onChanged: duration.inMilliseconds <= 0 || !isActive
                      ? null
                      : (value) => controller.seek(
                          Duration(milliseconds: value.round()),
                        ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDuration(position),
                    style: theme.textTheme.bodySmall,
                  ),
                  Text(
                    _formatDuration(duration),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _toggle(
    LibraryAudioPlayerController controller,
    bool isActive,
    bool isPlaying,
  ) {
    if (isPlaying) {
      controller.pause();
    } else if (isActive) {
      controller.resume();
    } else {
      controller.play(content.id, content.audioPath!);
    }
  }
}

class _MissingAudioCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.headphones_outlined),
        title: Text(l10n.audioLabel),
        subtitle: Text(l10n.audioUnavailable),
      ),
    );
  }
}

class _VideoCard extends StatelessWidget {
  const _VideoCard({required this.content});

  final SpiritualContent content;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final hasLink = content.videoUrl != null;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            height: 120,
            width: double.infinity,
            color: Theme.of(context).colorScheme.secondaryContainer,
            alignment: Alignment.center,
            child: Icon(
              Icons.play_circle_outline_rounded,
              size: 44,
              color: Theme.of(context).colorScheme.onSecondaryContainer,
            ),
          ),
          ListTile(
            title: Text(l10n.videoLabel),
            trailing: hasLink
                ? TextButton(
                    onPressed: () => _openVideo(context, content.videoUrl!),
                    child: Text(l10n.openVideo),
                  )
                : null,
          ),
        ],
      ),
    );
  }

  Future<void> _openVideo(BuildContext context, String url) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final uri = Uri.tryParse(url.trim());
    final launched = uri == null
        ? false
        : await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.contentUnavailable)));
    }
  }
}

String _formatDuration(Duration value) {
  final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
  final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}
