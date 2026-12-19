import 'package:shared_preferences/shared_preferences.dart';

import '../domain/campaign_models.dart';
import 'local_collection_store.dart';

/// Local persistence for the lightweight workspace activity list.
class WorkspaceActivityRepository {
  WorkspaceActivityRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<WorkspaceActivity>(
        preferences,
        'digimala.workspace.activity.v1',
        WorkspaceActivity.fromJson,
        (activity) => activity.toJson(),
      );

  /// Entries older than this are dropped on save; the dashboard only ever
  /// shows the newest few.
  static const maxEntries = 60;

  final LocalCollectionStore<WorkspaceActivity> _store;

  List<WorkspaceActivity> loadAll() {
    final seen = <String>{};
    final items = <WorkspaceActivity>[];
    for (final activity in _store.loadAll()) {
      if (seen.add(activity.id)) items.add(activity);
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> saveAll(List<WorkspaceActivity> activities) {
    final trimmed = [...activities]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _store.replaceAll(
      trimmed.length > maxEntries ? trimmed.sublist(0, maxEntries) : trimmed,
    );
  }
}
