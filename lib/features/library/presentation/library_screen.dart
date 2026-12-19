import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/screen_padding.dart';
import '../../../l10n/localization_extensions.dart';
import '../../workspace/presentation/widgets/campaign_widgets.dart'
    show CompactEmptyState;
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../domain/library_models.dart';
import '../providers/library_controller.dart';
import 'widgets/library_widgets.dart';

/// Spiritual Library home. Search, category shortcuts, Featured, Recently
/// Viewed, Saved, and — when a workspace is selected — that workspace's own
/// content. Kept low-text and free of a huge content grid.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _searchController = TextEditingController();
  var _query = '';
  ContentCategory? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final workspace = ref.watch(workspaceControllerProvider).selectedWorkspace;
    final workspaceId = workspace?.id;
    final library = ref.watch(libraryControllerProvider);
    final access = workspaceId == null
        ? null
        : ref.watch(workspaceAccessProvider(workspaceId));
    final searching = _query.trim().isNotEmpty || _category != null;
    final results = searching
        ? library.search(
            workspaceId: workspaceId,
            query: _query,
            category: _category,
          )
        : const <SpiritualContent>[];

    return Scaffold(
      body: SafeArea(
        child: ScreenPadding(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.spiritualLibrary,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  if (access?.can(WorkspacePermission.manageLibrary) ?? false)
                    IconButton.filledTonal(
                      tooltip: l10n.addContent,
                      onPressed: () =>
                          context.push('/workspaces/$workspaceId/library/new'),
                      icon: const Icon(Icons.add_rounded),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: l10n.searchLabel,
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () => setState(() {
                            _searchController.clear();
                            _query = '';
                          }),
                        ),
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 78,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ContentCategory.values.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = ContentCategory.values[index];
                    return CategoryShortcut(
                      category: category,
                      selected: _category == category,
                      onTap: () => setState(
                        () =>
                            _category = _category == category ? null : category,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (searching)
                _ResultsSection(results: results)
              else
                _LibraryHomeSections(
                  workspaceId: workspaceId,
                  library: library,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultsSection extends ConsumerWidget {
  const _ResultsSection({required this.results});

  final List<SpiritualContent> results;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final library = ref.watch(libraryControllerProvider);
    if (results.isEmpty) {
      return CompactEmptyState(
        icon: Icons.search_off_rounded,
        label: l10n.noContent,
      );
    }
    return Column(
      children: [
        for (final item in results)
          ContentCard(
            content: item,
            saved: library.isSaved(item.id),
            onTap: () => context.push('/library/${item.id}'),
          ),
      ],
    );
  }
}

class _LibraryHomeSections extends ConsumerWidget {
  const _LibraryHomeSections({
    required this.workspaceId,
    required this.library,
  });

  final String? workspaceId;
  final LibraryState library;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final wsId = workspaceId;
    final featured = library.featured(workspaceId);
    final recent = library.recentlyViewedContent(workspaceId);
    final saved = library.savedContent(workspaceId);
    final workspaceContent = wsId == null
        ? const <SpiritualContent>[]
        : library.workspaceOwnedContent(wsId, includeManaged: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (featured.isNotEmpty) ...[
          _SectionLabel(l10n.featured),
          for (final item in featured)
            ContentCard(
              content: item,
              saved: library.isSaved(item.id),
              onTap: () => context.push('/library/${item.id}'),
            ),
          const SizedBox(height: 10),
        ],
        if (workspaceId != null &&
            (ref
                    .watch(workspaceAccessProvider(workspaceId!))
                    .can(WorkspacePermission.manageLibrary) ||
                workspaceContent.isNotEmpty)) ...[
          Row(
            children: [
              Expanded(child: _SectionLabel(l10n.workspaceLibrary)),
              if (ref
                  .watch(workspaceAccessProvider(workspaceId!))
                  .can(WorkspacePermission.manageLibrary))
                TextButton(
                  onPressed: () =>
                      context.push('/workspaces/$workspaceId/library/manage'),
                  child: Text(l10n.editContent),
                ),
            ],
          ),
          for (final item in workspaceContent.take(5))
            ContentCard(
              content: item,
              saved: library.isSaved(item.id),
              onTap: () => context.push('/library/${item.id}'),
            ),
          const SizedBox(height: 10),
        ],
        if (recent.isNotEmpty) ...[
          _SectionLabel(l10n.recentlyViewed),
          for (final item in recent.take(5))
            ContentCard(
              content: item,
              saved: library.isSaved(item.id),
              onTap: () => context.push('/library/${item.id}'),
            ),
          const SizedBox(height: 10),
        ],
        _SectionLabel(l10n.saved),
        if (saved.isEmpty)
          CompactEmptyState(
            icon: Icons.bookmark_border_rounded,
            label: l10n.noContent,
          )
        else
          for (final item in saved)
            ContentCard(
              content: item,
              saved: true,
              onTap: () => context.push('/library/${item.id}'),
            ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(label, style: Theme.of(context).textTheme.titleSmall),
  );
}
