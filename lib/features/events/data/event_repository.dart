import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/event_models.dart';

/// Local persistence for workspace events.
class WorkspaceEventRepository {
  WorkspaceEventRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<WorkspaceEvent>(
        preferences,
        'digimala.events.events.v1',
        WorkspaceEvent.fromJson,
        (event) => event.toJson(),
      );

  final LocalCollectionStore<WorkspaceEvent> _store;

  List<WorkspaceEvent> loadAll() {
    final seen = <String>{};
    final items = <WorkspaceEvent>[];
    for (final event in _store.loadAll()) {
      if (seen.add(event.id)) items.add(event);
    }
    return items;
  }

  Future<void> saveAll(List<WorkspaceEvent> events) =>
      _store.replaceAll(events);
}
