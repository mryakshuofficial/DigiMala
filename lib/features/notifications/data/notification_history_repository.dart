import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/notification_models.dart';

/// Local persistence for the lightweight notification history list.
class NotificationHistoryRepository {
  NotificationHistoryRepository(SharedPreferences preferences)
    : _store = LocalCollectionStore<AppNotification>(
        preferences,
        'digimala.notifications.history.v1',
        AppNotification.fromJson,
        (item) => item.toJson(),
      );

  /// History is a quick recent-activity list, not a permanent record.
  static const maxEntries = 100;

  final LocalCollectionStore<AppNotification> _store;

  List<AppNotification> loadAll() {
    final seen = <String>{};
    final items = <AppNotification>[];
    for (final item in _store.loadAll()) {
      if (seen.add(item.id)) items.add(item);
    }
    items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return items;
  }

  Future<void> saveAll(List<AppNotification> items) {
    final sorted = [...items]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return _store.replaceAll(
      sorted.length > maxEntries ? sorted.sublist(0, maxEntries) : sorted,
    );
  }
}
