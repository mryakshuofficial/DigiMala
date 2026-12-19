import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../workspace/data/local_collection_store.dart';
import '../domain/library_models.dart';

/// Local persistence for bookmarked content and the recently-viewed list.
class SavedContentRepository {
  SavedContentRepository(SharedPreferences preferences)
    : _preferences = preferences,
      _saved = LocalCollectionStore<SavedContentEntry>(
        preferences,
        'digimala.library.saved.v1',
        SavedContentEntry.fromJson,
        (entry) => entry.toJson(),
      );

  static const _recentKey = 'digimala.library.recently_viewed.v1';
  static const _readingPrefsKey = 'digimala.library.reading_prefs.v1';
  static const _scrollPositionsKey = 'digimala.library.scroll_positions.v1';
  static const recentLimit = 20;

  final SharedPreferences _preferences;
  final LocalCollectionStore<SavedContentEntry> _saved;

  List<SavedContentEntry> loadSaved() {
    final seen = <String>{};
    final items = <SavedContentEntry>[];
    for (final entry in _saved.loadAll()) {
      if (seen.add(entry.contentId)) items.add(entry);
    }
    return items;
  }

  Future<void> saveSaved(List<SavedContentEntry> entries) =>
      _saved.replaceAll(entries);

  /// Most-recently-viewed content id first, capped at [recentLimit].
  List<String> loadRecentlyViewed() {
    final raw = _preferences.getStringList(_recentKey);
    if (raw == null) return const [];
    final seen = <String>{};
    final items = <String>[];
    for (final id in raw) {
      if (id.isNotEmpty && seen.add(id)) items.add(id);
      if (items.length >= recentLimit) break;
    }
    return items;
  }

  Future<void> saveRecentlyViewed(List<String> ids) =>
      _preferences.setStringList(_recentKey, ids.take(recentLimit).toList());

  ReadingPreferences loadReadingPreferences() {
    final raw = _preferences.getString(_readingPrefsKey);
    if (raw == null) return const ReadingPreferences();
    try {
      return ReadingPreferences.fromJson(
        jsonDecode(raw) as Map<String, Object?>,
      );
    } on Object {
      return const ReadingPreferences();
    }
  }

  Future<void> saveReadingPreferences(ReadingPreferences preferences) =>
      _preferences.setString(
        _readingPrefsKey,
        jsonEncode(preferences.toJson()),
      );

  /// Scroll offset per content id, so a reader can resume where they left off.
  Map<String, double> loadScrollPositions() {
    final raw = _preferences.getString(_scrollPositionsKey);
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is num)
            entry.key as String: (entry.value as num).toDouble(),
      };
    } on Object {
      return const {};
    }
  }

  Future<void> saveScrollPositions(Map<String, double> positions) =>
      _preferences.setString(_scrollPositionsKey, jsonEncode(positions));
}
