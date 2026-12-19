import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local JSON list storage shared by the membership repositories.
///
/// Each repository owns one key. Damaged records are skipped instead of
/// dropping the whole collection, so a single bad entry cannot wipe a
/// workspace. Replacing this class with a remote data source is enough to
/// move the feature to a backend later.
class LocalCollectionStore<T> {
  /// Arguments in order: preferences, storage key, decoder, encoder.
  const LocalCollectionStore(
    this._preferences,
    this._storageKey,
    this._decode,
    this._encode,
  );

  final SharedPreferences _preferences;
  final String _storageKey;
  final T Function(Map<String, Object?> json) _decode;
  final Map<String, Object?> Function(T value) _encode;

  List<T> loadAll() {
    final raw = _preferences.getString(_storageKey);
    if (raw == null) return const [];
    final items = <T>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      for (final entry in decoded) {
        if (entry is! Map) continue;
        try {
          items.add(_decode(entry.cast<String, Object?>()));
        } on Object {
          // Skip only the damaged record.
        }
      }
    } on Object {
      return const [];
    }
    return items;
  }

  Future<void> replaceAll(List<T> items) {
    return _preferences.setString(
      _storageKey,
      jsonEncode(items.map(_encode).toList()),
    );
  }
}
