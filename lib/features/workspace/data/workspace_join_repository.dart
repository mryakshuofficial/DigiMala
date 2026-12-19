import 'package:shared_preferences/shared_preferences.dart';

import '../domain/membership_models.dart';
import 'local_collection_store.dart';

/// Local persistence for workspace join requests.
class WorkspaceJoinRepository {
  WorkspaceJoinRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<WorkspaceJoinRequest>(
        preferences,
        'digimala.workspace.join_requests.v1',
        WorkspaceJoinRequest.fromJson,
        (request) => request.toJson(),
      );

  final LocalCollectionStore<WorkspaceJoinRequest> _store;

  List<WorkspaceJoinRequest> loadAll() {
    final seenPending = <String>{};
    final requests = <WorkspaceJoinRequest>[];
    for (final request in _store.loadAll()) {
      // Only one active request per user per workspace survives a reload.
      if (request.isPending &&
          !seenPending.add('${request.workspaceId}|${request.userId}')) {
        continue;
      }
      requests.add(request);
    }
    return requests;
  }

  Future<void> saveAll(List<WorkspaceJoinRequest> requests) =>
      _store.replaceAll(requests);
}
