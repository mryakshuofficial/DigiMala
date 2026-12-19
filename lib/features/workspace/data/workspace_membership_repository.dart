import 'package:shared_preferences/shared_preferences.dart';

import '../domain/membership_models.dart';
import 'local_collection_store.dart';

/// Local persistence for workspace members.
class WorkspaceMembershipRepository {
  WorkspaceMembershipRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<WorkspaceMember>(
        preferences,
        'digimala.workspace.members.v1',
        WorkspaceMember.fromJson,
        (member) => member.toJson(),
      );

  final LocalCollectionStore<WorkspaceMember> _store;

  List<WorkspaceMember> loadAll() {
    final seen = <String>{};
    final members = <WorkspaceMember>[];
    for (final member in _store.loadAll()) {
      // One membership per user per workspace.
      if (seen.add('${member.workspaceId}|${member.userId}')) {
        members.add(member);
      }
    }
    return members;
  }

  Future<void> saveAll(List<WorkspaceMember> members) =>
      _store.replaceAll(members);
}
