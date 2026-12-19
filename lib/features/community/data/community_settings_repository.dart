import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/community_models.dart';

/// Local persistence for the per-workspace community settings.
class CommunitySettingsRepository {
  CommunitySettingsRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<CommunitySettings>(
        preferences,
        'digimala.community.settings.v1',
        CommunitySettings.fromJson,
        (settings) => settings.toJson(),
      );

  final LocalCollectionStore<CommunitySettings> _store;

  Map<String, CommunitySettings> loadAll() {
    return {
      for (final settings in _store.loadAll()) settings.workspaceId: settings,
    };
  }

  Future<void> saveAll(Map<String, CommunitySettings> settings) =>
      _store.replaceAll(settings.values.toList());
}
