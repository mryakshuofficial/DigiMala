import 'package:shared_preferences/shared_preferences.dart';

import '../domain/campaign_models.dart';
import 'local_collection_store.dart';

/// Local persistence for workspace and campaign jap contributions.
class CampaignContributionRepository {
  CampaignContributionRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<CampaignContribution>(
        preferences,
        'digimala.workspace.contributions.v1',
        CampaignContribution.fromJson,
        (contribution) => contribution.toJson(),
      );

  final LocalCollectionStore<CampaignContribution> _store;

  List<CampaignContribution> loadAll() {
    final seenIds = <String>{};
    final seenSessions = <String>{};
    final items = <CampaignContribution>[];
    for (final contribution in _store.loadAll()) {
      if (!seenIds.add(contribution.id)) continue;
      // A mala session may only ever produce one contribution record.
      final sessionId = contribution.sessionId;
      if (sessionId != null &&
          !seenSessions.add('${contribution.workspaceId}|$sessionId')) {
        continue;
      }
      items.add(contribution);
    }
    return items;
  }

  Future<void> saveAll(List<CampaignContribution> contributions) =>
      _store.replaceAll(contributions);
}
