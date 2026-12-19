import 'package:shared_preferences/shared_preferences.dart';

import '../domain/membership_models.dart';
import 'local_collection_store.dart';

/// Local persistence for workspace invitations.
class WorkspaceInvitationRepository {
  WorkspaceInvitationRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<WorkspaceInvitation>(
        preferences,
        'digimala.workspace.invitations.v1',
        WorkspaceInvitation.fromJson,
        (invitation) => invitation.toJson(),
      );

  final LocalCollectionStore<WorkspaceInvitation> _store;

  List<WorkspaceInvitation> loadAll() {
    final seenPending = <String>{};
    final invitations = <WorkspaceInvitation>[];
    for (final invitation in _store.loadAll()) {
      final key =
          '${invitation.workspaceId}|${normalizeIdentifier(invitation.identifier)}';
      if (invitation.isPending && !seenPending.add(key)) continue;
      invitations.add(invitation);
    }
    return invitations;
  }

  Future<void> saveAll(List<WorkspaceInvitation> invitations) =>
      _store.replaceAll(invitations);
}
