import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/event_models.dart';

/// Local persistence for event registrations.
class EventRegistrationRepository {
  EventRegistrationRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<EventRegistration>(
        preferences,
        'digimala.events.registrations.v1',
        EventRegistration.fromJson,
        (registration) => registration.toJson(),
      );

  final LocalCollectionStore<EventRegistration> _store;

  List<EventRegistration> loadAll() {
    // Deterministic ids already enforce one registration per member per
    // event; de-duplicating here protects against a hand-edited file too.
    final seen = <String>{};
    final items = <EventRegistration>[];
    for (final registration in _store.loadAll()) {
      if (seen.add(registration.id)) items.add(registration);
    }
    return items;
  }

  Future<void> saveAll(List<EventRegistration> registrations) =>
      _store.replaceAll(registrations);
}
