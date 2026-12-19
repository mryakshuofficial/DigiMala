import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/library_models.dart';
import 'sample_library_content.dart';

/// Local persistence for spiritual content. Holds both DigiMala's sample
/// library and workspace-added content in one store — [SpiritualContent
/// .workspaceId] is what separates the two scopes, not separate storage.
class SpiritualLibraryRepository {
  SpiritualLibraryRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<SpiritualContent>(
        preferences,
        'digimala.library.content.v1',
        SpiritualContent.fromJson,
        (content) => content.toJson(),
      );

  final LocalCollectionStore<SpiritualContent> _store;

  /// Sample content is seeded in-memory on every load rather than written to
  /// storage, so a future real content source can replace it without a
  /// migration — only workspace-added items are ever persisted here.
  List<SpiritualContent> loadAll() {
    final seen = <String>{};
    final items = <SpiritualContent>[];
    for (final content in sampleLibraryContent) {
      if (seen.add(content.id)) items.add(content);
    }
    for (final content in _store.loadAll()) {
      if (seen.add(content.id)) items.add(content);
    }
    return items;
  }

  /// Persists only workspace-owned content; sample content is never written.
  Future<void> saveWorkspaceContent(List<SpiritualContent> content) =>
      _store.replaceAll([
        for (final item in content)
          if (item.isWorkspaceContent) item,
      ]);
}
