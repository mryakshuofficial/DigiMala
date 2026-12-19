import 'dart:convert';
import 'dart:math';

final _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

final _random = Random.secure();

bool isValidUuid(String? value) =>
    value != null && _uuidPattern.hasMatch(value.trim());

String newUuid() {
  final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  return _formatBytesAsUuid(bytes);
}

/// Converts any client/local identifier into a valid, deterministic UUID so
/// legacy local records (e.g. `workspace_123...` or `session_123...`) map
/// cleanly to Supabase `uuid` primary keys without duplicate rows.
String deterministicUuid(String raw) {
  final trimmed = raw.trim();
  if (isValidUuid(trimmed)) return trimmed.toLowerCase();
  final data = utf8.encode('digimala:$trimmed');
  final bytes = List<int>.filled(16, 0);
  var h1 = 0x811c9dc5;
  var h2 = 0x9e3779b9;
  for (var i = 0; i < data.length; i++) {
    h1 ^= data[i];
    h1 = (h1 * 0x01000193) & 0xffffffff;
    h2 = (h2 ^ ((data[i] + i) & 0xff)) & 0xffffffff;
    h2 = ((h2 << 5) | (h2 >>> 27)) & 0xffffffff;
    bytes[i % 16] = (bytes[i % 16] ^ ((h1 + h2 + i) & 0xff)) & 0xff;
  }
  for (var round = 0; round < 16; round++) {
    h1 = ((h1 * 1664525) + 1013904223 + round) & 0xffffffff;
    h2 = ((h2 * 214013) + 2531011 + bytes[round]) & 0xffffffff;
    bytes[round] = (bytes[round] ^ ((h1 >> 16) ^ (h2 >> 8))) & 0xff;
  }
  bytes[6] = (bytes[6] & 0x0f) | 0x50;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  return _formatBytesAsUuid(bytes);
}

String _formatBytesAsUuid(List<int> bytes) {
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20, 32)}';
}
