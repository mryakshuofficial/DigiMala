import 'package:shared_preferences/shared_preferences.dart';

import '../domain/campaign_models.dart';
import 'local_collection_store.dart';

/// Local persistence for group jap campaigns and their drafts.
class JapCampaignRepository {
  JapCampaignRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<JapCampaign>(
        preferences,
        'digimala.workspace.campaigns.v1',
        JapCampaign.fromJson,
        (campaign) => campaign.toJson(),
      );

  final LocalCollectionStore<JapCampaign> _store;

  List<JapCampaign> loadAll() {
    final seen = <String>{};
    final campaigns = <JapCampaign>[];
    for (final campaign in _store.loadAll()) {
      if (seen.add(campaign.id)) campaigns.add(campaign);
    }
    return campaigns;
  }

  Future<void> saveAll(List<JapCampaign> campaigns) =>
      _store.replaceAll(campaigns);
}
