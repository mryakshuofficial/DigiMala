import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BackendSessionStore {
  const BackendSessionStore(this._storage);

  static const _accessTokenKey = 'digimala.secure.access_token.v1';
  static const _refreshTokenKey = 'digimala.secure.refresh_token.v1';

  final FlutterSecureStorage _storage;

  Future<String?> readAccessToken() => _storage.read(key: _accessTokenKey);

  Future<String?> readRefreshToken() => _storage.read(key: _refreshTokenKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
  }

  Future<void> clear() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }
}
