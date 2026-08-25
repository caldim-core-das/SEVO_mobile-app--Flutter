import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../config/env.dart';

/// Secure token storage backed by Android Keystore.
///
/// SECURITY RULE: This is the ONLY place tokens may be stored.
/// Never use SharedPreferences, Hive (unencrypted), or plain files for tokens.
class SecureStorage {
  SecureStorage() : _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  final FlutterSecureStorage _storage;

  // ── Access token ──────────────────────────────────────────────────────────
  Future<String?> getAccessToken() =>
      _storage.read(key: Env.keyAccessToken);

  Future<void> setAccessToken(String token) =>
      _storage.write(key: Env.keyAccessToken, value: token);

  // ── Refresh token ─────────────────────────────────────────────────────────
  Future<String?> getRefreshToken() =>
      _storage.read(key: Env.keyRefreshToken);

  Future<void> setRefreshToken(String token) =>
      _storage.write(key: Env.keyRefreshToken, value: token);

  // ── User JSON ─────────────────────────────────────────────────────────────
  Future<String?> getUserJson() =>
      _storage.read(key: Env.keyUserJson);

  Future<void> setUserJson(String json) =>
      _storage.write(key: Env.keyUserJson, value: json);

  // ── Cart Storage (Persistent Offline Basket) ──────────────────────────────
  Future<String?> getCartJson() =>
      _storage.read(key: 'calservices_persistent_cart');

  Future<void> setCartJson(String json) =>
      _storage.write(key: 'calservices_persistent_cart', value: json);

  Future<void> clearCartStorage() =>
      _storage.delete(key: 'calservices_persistent_cart');

  // ── Selected Address Storage ──────────────────────────────────────────────
  Future<String?> getSelectedAddressJson() =>
      _storage.read(key: 'calservices_selected_address');

  Future<void> setSelectedAddressJson(String json) =>
      _storage.write(key: 'calservices_selected_address', value: json);

  Future<void> clearSelectedAddress() =>
      _storage.delete(key: 'calservices_selected_address');

  // ── Clear all (logout) ────────────────────────────────────────────────────
  Future<void> clearAll() async {
    await _storage.delete(key: Env.keyAccessToken);
    await _storage.delete(key: Env.keyRefreshToken);
    await _storage.delete(key: Env.keyUserJson);
  }

  // ── Has active session ────────────────────────────────────────────────────
  Future<bool> hasAccessToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}

// ── Provider ─────────────────────────────────────────────────────────────────
final secureStorageProvider = Provider<SecureStorage>((_) => SecureStorage());
