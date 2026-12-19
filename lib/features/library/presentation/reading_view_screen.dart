import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/localization_extensions.dart';
import '../domain/library_models.dart';
import '../providers/library_controller.dart';

/// Calm, distraction-free reading view for Aarti/Chalisa/Shlok/Stotra/Katha/
/// Scripture content. Respects the app's existing theme rather than adding a
/// second light/dark toggle; only the reading-specific controls (font size,
/// line spacing, bookmark) live here.
class ReadingViewScreen extends ConsumerStatefulWidget {
  const ReadingViewScreen({required this.contentId, super.key});

  final String contentId;

  @override
  ConsumerState<ReadingViewScreen> createState() => _ReadingViewScreenState();
}

class _ReadingViewScreenState extends ConsumerState<ReadingViewScreen> {
  final _scrollController = ScrollController();
  var _restored = false;

  @override
  void dispose() {
    _saveScrollPosition();
    _scrollController.dispose();
    super.dispose();
  }

  void _saveScrollPosition() {
    if (!_scrollController.hasClients) return;
    ref
        .read(libraryControllerProvider.notifier)
        .setScrollPosition(widget.contentId, _scrollController.offset);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final library = ref.watch(libraryControllerProvider);
    final content = library.contentById(widget.contentId);
    if (content == null || content.textContent == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(l10n.noContent)),
      );
    }
    final saved = library.isSaved(content.id);
    final prefs = library.readingPreferences;

    if (!_restored) {
      _restored = true;
      final offset = library.scrollPositionOf(content.id);
      if (offset != null && offset > 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.jumpTo(
              offset.clamp(0, _scrollController.position.maxScrollExtent),
            );
          }
        });
      }
    }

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
        child: Column(
          children: [
            Expanded(
              child: NotificationListener<ScrollEndNotification>(
                onNotification: (notification) {
                  _saveScrollPosition();
                  return false;
                },
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    content.textContent!,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontSize:
                          (theme.textTheme.bodyLarge?.fontSize ?? 16) *
                          prefs.fontScale,
                      height: 1.5 * prefs.lineSpacingScale,
                    ),
                  ),
                ),
              ),
            ),
            _ReadingControls(prefs: prefs),
          ],
        ),
      ),
    );
  }
}

class _ReadingControls extends ConsumerWidget {
  const _ReadingControls({required this.prefs});

  final ReadingPreferences prefs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(libraryControllerProvider.notifier);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'A-',
              icon: const Icon(Icons.text_decrease_rounded),
              onPressed: () => controller.setReadingPreferences(
                prefs.copyWith(fontScale: prefs.fontScale - 0.1),
              ),
            ),
            IconButton(
              tooltip: 'A+',
              icon: const Icon(Icons.text_increase_rounded),
              onPressed: () => controller.setReadingPreferences(
                prefs.copyWith(fontScale: prefs.fontScale + 0.1),
              ),
            ),
            IconButton(
              tooltip: 'Line spacing -',
              icon: const Icon(Icons.format_line_spacing_rounded),
              onPressed: () => controller.setReadingPreferences(
                prefs.copyWith(lineSpacingScale: prefs.lineSpacingScale - 0.1),
              ),
            ),
            IconButton(
              tooltip: 'Line spacing +',
              icon: const Icon(Icons.notes_rounded),
              onPressed: () => controller.setReadingPreferences(
                prefs.copyWith(lineSpacingScale: prefs.lineSpacingScale + 0.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
