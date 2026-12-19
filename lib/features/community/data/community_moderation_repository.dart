import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/community_models.dart';

/// Local persistence for content reports.
class CommunityModerationRepository {
  CommunityModerationRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<CommunityReport>(
        preferences,
        'digimala.community.reports.v1',
        CommunityReport.fromJson,
        (report) => report.toJson(),
      );

  final LocalCollectionStore<CommunityReport> _store;

  List<CommunityReport> loadAll() {
    // The report id already encodes content + reporter, so de-duplicating by
    // id is enough to stop repeated identical reports.
    final seen = <String>{};
    final items = <CommunityReport>[];
    for (final report in _store.loadAll()) {
      if (seen.add(report.id)) items.add(report);
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> saveAll(List<CommunityReport> reports) =>
      _store.replaceAll(reports);
}
