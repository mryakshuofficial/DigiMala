import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/uuid_util.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/sync/sync_controller.dart';
import '../../../core/sync/sync_models.dart';
import '../../workspace/domain/permission_models.dart';
import '../../workspace/providers/workspace_controller.dart';
import '../../workspace/services/workspace_permission_service.dart';
import '../data/library_repository.dart';
import '../data/saved_content_repository.dart';
import '../domain/library_models.dart';

final spiritualLibraryRepositoryProvider = Provider<SpiritualLibraryRepository>(
  (ref) => SpiritualLibraryRepository(ref.watch(sharedPreferencesProvider)),
);

final savedContentRepositoryProvider = Provider<SavedContentRepository>(
  (ref) => SavedContentRepository(ref.watch(sharedPreferencesProvider)),
);

final libraryControllerProvider =
    NotifierProvider<LibraryController, LibraryState>(LibraryController.new);

/// Everything the Add/Edit Content form collects.
class ContentDraftInput {
  const ContentDraftInput({
    required this.title,
    required this.category,
    required this.language,
    this.deityOrTopic,
    this.shortDescription,
    this.textContent,
    this.imagePath,
    this.audioPath,
    this.videoUrl,
    this.durationSeconds,
    this.sourceName,
    this.speakerName,
  });

  final String title;
  final ContentCategory category;
  final ContentLanguage language;
  final String? deityOrTopic;
  final String? shortDescription;
  final String? textContent;
  final String? imagePath;
  final String? audioPath;
  final String? videoUrl;
  final int? durationSeconds;
  final String? sourceName;
  final String? speakerName;

  bool get isValid => title.trim().isNotEmpty;
}

class LibraryController extends Notifier<LibraryState> {
  final _random = Random();
  var _busy = false;

  @override
  LibraryState build() {
    ref.listen(workspaceControllerProvider, (previous, next) {
      _dropOrphans({for (final item in next.workspaces) item.id});
    });
    final known = {
      for (final item in ref.read(workspaceControllerProvider).workspaces)
        item.id,
    };
    final savedRepo = ref.read(savedContentRepositoryProvider);
    return _reconcile(
      LibraryState(
        content: ref.read(spiritualLibraryRepositoryProvider).loadAll(),
        saved: savedRepo.loadSaved(),
        recentlyViewed: savedRepo.loadRecentlyViewed(),
        readingPreferences: savedRepo.loadReadingPreferences(),
        scrollPositions: savedRepo.loadScrollPositions(),
      ),
      known,
    );
  }

  // -------------------------------------------------------- viewing/saving

  void recordView(String contentId) {
    if (state.contentById(contentId) == null) return;
    final ids = [
      contentId,
      for (final id in state.recentlyViewed)
        if (id != contentId) id,
    ];
    final capped = ids.length > SavedContentRepository.recentLimit
        ? ids.sublist(0, SavedContentRepository.recentLimit)
        : ids;
    state = state.copyWith(recentlyViewed: capped);
    ref.read(savedContentRepositoryProvider).saveRecentlyViewed(capped);
  }

  /// Toggles the bookmark; a duplicate save is a no-op by construction since
  /// entries are keyed by content id.
  void toggleSaved(String contentId) {
    final isSaved = state.isSaved(contentId);
    final entries = isSaved
        ? state.saved.where((item) => item.contentId != contentId).toList()
        : [
            ...state.saved,
            SavedContentEntry(contentId: contentId, savedAt: DateTime.now()),
          ];
    state = state.copyWith(saved: entries);
    ref.read(savedContentRepositoryProvider).saveSaved(entries);
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.savedLibraryState,
            entityId: contentId,
            payload: {'saved': !isSaved},
          ),
    );
  }

  void setReadingPreferences(ReadingPreferences preferences) {
    state = state.copyWith(readingPreferences: preferences);
    ref
        .read(savedContentRepositoryProvider)
        .saveReadingPreferences(preferences);
  }

  void setScrollPosition(String contentId, double offset) {
    final positions = {...state.scrollPositions, contentId: offset};
    state = state.copyWith(scrollPositions: positions);
    ref.read(savedContentRepositoryProvider).saveScrollPositions(positions);
  }

  // ---------------------------------------------------- workspace content

  PermissionResult addWorkspaceContent(
    ContentDraftInput input, {
    required String workspaceId,
    required WorkspaceAccess actor,
  }) {
    if (!input.isValid) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageLibrary)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    if (_busy) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    _busy = true;
    try {
      final now = DateTime.now();
      final content = SpiritualContent(
        id: _newId('content'),
        workspaceId: workspaceId,
        title: input.title.trim(),
        category: input.category,
        language: input.language,
        deityOrTopic: input.deityOrTopic,
        shortDescription: input.shortDescription,
        textContent: input.textContent,
        imagePath: input.imagePath,
        audioPath: input.audioPath,
        videoUrl: input.videoUrl,
        durationSeconds: input.durationSeconds,
        sourceName: input.sourceName,
        speakerName: input.speakerName,
        isOfficial: false,
        status: ContentStatus.active,
        createdBy: actor.userId,
        createdAt: now,
        updatedAt: now,
      );
      _apply(content: [...state.content, content]);
      _enqueueContent(content);
      return const PermissionResult.allowed();
    } finally {
      _busy = false;
    }
  }

  PermissionResult editWorkspaceContent(
    String contentId,
    ContentDraftInput input, {
    required WorkspaceAccess actor,
  }) {
    final content = state.contentById(contentId);
    if (content == null || !content.isWorkspaceContent || !input.isValid) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageLibrary)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = content.copyWith(
      title: input.title.trim(),
      category: input.category,
      language: input.language,
      deityOrTopic: input.deityOrTopic,
      shortDescription: input.shortDescription,
      textContent: input.textContent,
      imagePath: input.imagePath,
      audioPath: input.audioPath,
      videoUrl: input.videoUrl,
      durationSeconds: input.durationSeconds,
      sourceName: input.sourceName,
      speakerName: input.speakerName,
    );
    _replaceContent(updated);
    _enqueueContent(updated);
    return const PermissionResult.allowed();
  }

  PermissionResult setContentStatus(
    String contentId, {
    required WorkspaceAccess actor,
    required ContentStatus status,
  }) {
    final content = state.contentById(contentId);
    // Official DigiMala sample content is never editable by a workspace.
    if (content == null || !content.isWorkspaceContent) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageLibrary)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    final updated = content.copyWith(status: status);
    _replaceContent(updated);
    _enqueueContent(updated);
    return const PermissionResult.allowed();
  }

  /// Only a draft may be permanently deleted.
  PermissionResult deleteDraft(
    String contentId, {
    required WorkspaceAccess actor,
  }) {
    final content = state.contentById(contentId);
    if (content == null || !content.isWorkspaceContent || !content.isDraft) {
      return const PermissionResult.denied(PermissionDenial.disabled);
    }
    if (!actor.can(WorkspacePermission.manageLibrary)) {
      return const PermissionResult.denied(PermissionDenial.insufficientRole);
    }
    _apply(
      content: state.content.where((item) => item.id != contentId).toList(),
    );
    return const PermissionResult.allowed();
  }

  // ------------------------------------------------------------- internals

  void _replaceContent(SpiritualContent content) {
    _apply(
      content: [
        for (final item in state.content)
          if (item.id == content.id) content else item,
      ],
    );
  }

  void _dropOrphans(Set<String> known) {
    final next = _reconcile(state, known);
    if (!identical(next, state)) {
      state = next;
      _persistContent();
    }
  }

  LibraryState _reconcile(LibraryState current, Set<String> known) {
    final content = [
      for (final item in current.content)
        if (!item.isWorkspaceContent || known.contains(item.workspaceId)) item,
    ];
    if (content.length == current.content.length) return current;
    return current.copyWith(content: content);
  }

  void _apply({List<SpiritualContent>? content}) {
    state = state.copyWith(content: content ?? state.content);
    _persistContent();
  }

  void _persistContent() {
    ref
        .read(spiritualLibraryRepositoryProvider)
        .saveWorkspaceContent(state.content);
  }

  void mergeFromRemote({
    required List<SpiritualContent> remoteContent,
    required Set<String> savedIds,
  }) {
    final contentMap = <String, SpiritualContent>{
      for (final c in state.content) deterministicUuid(c.id): c,
    };
    for (final c in remoteContent) {
      contentMap[deterministicUuid(c.id)] = c;
    }
    final savedEntries = <String, SavedContentEntry>{
      for (final s in state.saved) deterministicUuid(s.contentId): s,
    };
    for (final id in savedIds) {
      final key = deterministicUuid(id);
      savedEntries.putIfAbsent(
        key,
        () => SavedContentEntry(contentId: id, savedAt: DateTime.now()),
      );
    }
    final nextSaved = savedEntries.values.toList();
    state = state.copyWith(
      content: contentMap.values.toList(),
      saved: nextSaved,
    );
    _persistContent();
    ref.read(savedContentRepositoryProvider).saveSaved(nextSaved);
  }

  void _enqueueContent(SpiritualContent content) {
    if (!content.isWorkspaceContent) return;
    unawaited(
      ref
          .read(syncControllerProvider.notifier)
          .enqueue(
            operationType: SyncOperationType.libraryUpsert,
            entityId: content.id,
            payload: content.toJson(),
          ),
    );
  }

  String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(100000)}';
}

class LibraryState {
  const LibraryState({
    required this.content,
    required this.saved,
    required this.recentlyViewed,
    required this.readingPreferences,
    required this.scrollPositions,
  });

  final List<SpiritualContent> content;
  final List<SavedContentEntry> saved;

  /// Most-recently-viewed content id first.
  final List<String> recentlyViewed;
  final ReadingPreferences readingPreferences;
  final Map<String, double> scrollPositions;

  SpiritualContent? contentById(String id) {
    for (final item in content) {
      if (item.id == id) return item;
    }
    return null;
  }

  bool isSaved(String contentId) =>
      saved.any((item) => item.contentId == contentId);

  double? scrollPositionOf(String contentId) => scrollPositions[contentId];

  /// Visible content for a given workspace context (or none for personal
  /// browsing). Hidden/draft workspace content is filtered out for everyone
  /// except when [includeManaged] is set for the library management screen.
  List<SpiritualContent> visibleFor(
    String? workspaceId, {
    bool includeManaged = false,
  }) => [
    for (final item in content)
      if ((!item.isWorkspaceContent || item.workspaceId == workspaceId) &&
          (item.isActive || includeManaged))
        item,
  ];

  List<SpiritualContent> featured(String? workspaceId) => [
    for (final item in visibleFor(workspaceId))
      if (item.isFeatured) item,
  ]..sort((a, b) => a.title.compareTo(b.title));

  List<SpiritualContent> recentlyViewedContent(String? workspaceId) {
    final visible = {for (final item in visibleFor(workspaceId)) item.id: item};
    return [
      for (final id in recentlyViewed)
        if (visible.containsKey(id)) visible[id]!,
    ];
  }

  List<SpiritualContent> savedContent(String? workspaceId) {
    final visible = {for (final item in visibleFor(workspaceId)) item.id: item};
    final sortedSaved = [...saved]
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return [
      for (final entry in sortedSaved)
        if (visible.containsKey(entry.contentId)) visible[entry.contentId]!,
    ];
  }

  List<SpiritualContent> workspaceOwnedContent(
    String workspaceId, {
    bool includeManaged = true,
  }) => [
    for (final item in content)
      if (item.workspaceId == workspaceId && (item.isActive || includeManaged))
        item,
  ];

  /// Local, in-memory search across title/category/topic/text. No backend.
  List<SpiritualContent> search({
    String? workspaceId,
    String query = '',
    ContentCategory? category,
    ContentLanguage? language,
    LibraryFilterScope scope = LibraryFilterScope.all,
  }) {
    final needle = query.trim().toLowerCase();
    final base = switch (scope) {
      LibraryFilterScope.saved => savedContent(workspaceId),
      _ => visibleFor(workspaceId),
    };
    return [
      for (final item in base)
        if (_matchesScope(item, scope) &&
            (category == null || item.category == category) &&
            (language == null || item.language == language) &&
            (needle.isEmpty || _matchesQuery(item, needle)))
          item,
    ];
  }

  bool _matchesScope(SpiritualContent item, LibraryFilterScope scope) =>
      switch (scope) {
        LibraryFilterScope.all => true,
        LibraryFilterScope.digimala => !item.isWorkspaceContent,
        LibraryFilterScope.workspace => item.isWorkspaceContent,
        LibraryFilterScope.saved => true,
      };

  bool _matchesQuery(SpiritualContent item, String needle) =>
      item.title.toLowerCase().contains(needle) ||
      item.category.name.toLowerCase().contains(needle) ||
      (item.deityOrTopic?.toLowerCase().contains(needle) ?? false) ||
      (item.textContent?.toLowerCase().contains(needle) ?? false);

  LibraryState copyWith({
    List<SpiritualContent>? content,
    List<SavedContentEntry>? saved,
    List<String>? recentlyViewed,
    ReadingPreferences? readingPreferences,
    Map<String, double>? scrollPositions,
  }) => LibraryState(
    content: content ?? this.content,
    saved: saved ?? this.saved,
    recentlyViewed: recentlyViewed ?? this.recentlyViewed,
    readingPreferences: readingPreferences ?? this.readingPreferences,
    scrollPositions: scrollPositions ?? this.scrollPositions,
  );
}
