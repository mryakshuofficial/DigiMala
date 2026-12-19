import 'package:shared_preferences/shared_preferences.dart';

import '../domain/campaign_models.dart';
import 'local_collection_store.dart';

/// Local persistence for the per-workspace jap target and privacy settings.
class WorkspaceDashboardSettingsRepository {
  WorkspaceDashboardSettingsRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<WorkspaceDashboardSettings>(
        preferences,
        'digimala.workspace.dashboard_settings.v1',
        WorkspaceDashboardSettings.fromJson,
        (settings) => settings.toJson(),
      );

  final LocalCollectionStore<WorkspaceDashboardSettings> _store;

  Map<String, WorkspaceDashboardSettings> loadAll() {
    final byWorkspace = <String, WorkspaceDashboardSettings>{};
    for (final settings in _store.loadAll()) {
      byWorkspace[settings.workspaceId] = settings;
    }
    return byWorkspace;
  }

  Future<void> saveAll(Map<String, WorkspaceDashboardSettings> settings) =>
      _store.replaceAll(settings.values.toList());
}
