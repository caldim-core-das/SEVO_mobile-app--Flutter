import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/response_normalizer.dart';
import '../../../core/storage/secure_storage.dart';
import '../domain/auth_models.dart';

/// Auth repository — all authentication API calls.
///
/// Endpoint contracts from Handover Bible §4:
///   POST /auth/customer/otp/request/
///   POST /auth/customer/otp/verify/
///   POST /auth/customer/profile/complete/
///   POST /auth/refresh/            ← BCR-001 (cookie-only currently)
///   POST /auth/logout/
class AuthRepository {
  AuthRepository({
    required this.api,
    required this.storage,
  });

  final ApiClient api;
  final SecureStorage storage;

  // ── OTP Request ──────────────────────────────────────────────────────────
  /// POST /auth/customer/otp/request/
  /// Body: {identifier: "...", channel: "phone" | "email"}
  Future<Result<Map<String, dynamic>>> requestOtp({
    required String identifier,
    required String channel,
  }) async {
    try {
      final ch = channel.trim().toLowerCase();
      final normChannel = (ch == 'sms' || ch == 'phone') ? 'phone' : 'email';
      final body = {
        'identifier': identifier.trim(),
        'channel': normChannel,
      };
      final response = await api.post('/auth/customer/otp/request/', data: body);
      return ResponseNormalizer.extract(
        response,
        (json) => json is Map<String, dynamic> ? json : <String, dynamic>{},
      );
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── OTP Verify ───────────────────────────────────────────────────────────
  /// POST /auth/customer/otp/verify/
  /// Returns [AuthVerifyResult] with access/refresh tokens + user profile.
  Future<Result<AuthVerifyResult>> verifyOtp({
    required String identifier,
    required String otp,
    required String channel,
  }) async {
    try {
      final ch = channel.trim().toLowerCase();
      final normChannel = (ch == 'sms' || ch == 'phone') ? 'phone' : 'email';
      final response = await api.post('/auth/customer/otp/verify/', data: {
        'identifier': identifier.trim(),
        'channel': normChannel,
        'otp_code': otp.trim(),
      });
      return ResponseNormalizer.extract(response, (json) {
        final map = json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{};
        final access = (map['access'] ?? map['auth_token'] ?? '').toString();
        final refresh = (map['refresh'] ?? map['refresh_token'] ?? '').toString();
        final isNew = map['is_new_customer'] == true || map['is_new_user'] == true;

        final userMap = map['user'] is Map<String, dynamic>
            ? map['user'] as Map<String, dynamic>
            : (map['user'] is Map
                ? Map<String, dynamic>.from(map['user'] as Map)
                : map);

        return AuthVerifyResult(
          access: access,
          refresh: refresh,
          user: UserProfile.fromJson(userMap),
          isNewUser: isNew,
        );
      });
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Profile Complete ─────────────────────────────────────────────────────
  /// POST /auth/customer/profile/complete/
  Future<Result<UserProfile>> completeProfile({
    required String name,
    String? email,
  }) async {
    try {
      final response = await api.post(
        '/auth/customer/profile/complete/',
        data: {
          'name': name,
          if (email != null && email.isNotEmpty) 'email': email,
        },
      );
      return ResponseNormalizer.extract(
        response,
        (json) => UserProfile.fromJson(
          json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{},
        ),
      );
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Logout ───────────────────────────────────────────────────────────────
  Future<void> logout() async {
    try {
      await api.post('/auth/logout/');
    } catch (_) {
      // Best-effort logout
    } finally {
      await storage.clearAll();
    }
  }

  // ── Restore session ──────────────────────────────────────────────────────
  /// Restores session from local storage. Returns null if no token found.
  /// NOTE: Call [validateSession] or [fetchProfile] to verify/sync the token with the server.
  Future<UserProfile?> restoreSession() async {
    if (!await storage.hasAccessToken()) return null;
    final userJson = await storage.getUserJson();
    if (userJson != null && userJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(userJson);
        return UserProfile.fromJson(
          Map<String, dynamic>.from(decoded as Map),
        );
      } catch (_) {}
    }
    // Token exists but cached user JSON is missing/corrupt — restore with placeholder and let fetchProfile() populate it
    return const UserProfile(id: 0, phone: '');
  }

  // ── Fetch Profile (non-destructive) ───────────────────────────────────────
  /// Fetches the latest profile from GET /auth/me/.
  /// If successful, updates the cached user JSON in secure storage.
  /// Never clears credentials on network errors, timeouts, or 500s.
  Future<UserProfile?> fetchProfile() async {
    if (!await storage.hasAccessToken()) return null;
    try {
      final response = await api.get('/auth/me/');
      if (response.statusCode == 200) {
        final data = response.data;
        if (data is Map) {
          final dataMap = Map<String, dynamic>.from(data);
          final userMap = dataMap['data'] is Map
              ? Map<String, dynamic>.from(dataMap['data'] as Map)
              : (dataMap['user'] is Map
                  ? Map<String, dynamic>.from(dataMap['user'] as Map)
                  : dataMap);
          final updated = UserProfile.fromJson(userMap);
          await storage.setUserJson(jsonEncode(updated.toJson()));
          return updated;
        }
      }
      return null;
    } catch (_) {
      // Network error / offline / timeout — do NOT clear storage!
      return null;
    }
  }

  // ── Validate session against server ──────────────────────────────────────
  /// Calls GET /api/auth/me/ to verify the stored access token is still valid.
  /// Returns true if valid or if network is temporarily unreachable.
  Future<bool> validateSession() async {
    if (!await storage.hasAccessToken()) return false;
    try {
      final response = await api.get('/auth/me/');
      return response.statusCode == 200;
    } on DioException catch (e) {
      // Only return false if the server explicitly responded with 401
      if (e.response?.statusCode == 401) {
        return false;
      }
      // For network errors/timeouts/500, treat session as still valid locally
      return true;
    } catch (_) {
      return true;
    }
  }

  // ── Persist tokens ────────────────────────────────────────────────────────
  Future<void> saveVerifyResult(AuthVerifyResult result) async {
    await storage.setAccessToken(result.access);
    if (result.refresh.isNotEmpty) {
      await storage.setRefreshToken(result.refresh);
    }
    await storage.setUserJson(jsonEncode(result.user.toJson()));
  }

  ApiError _toError(Object e) {
    if (e is ApiError) return e;
    if (e is DioException) {
      if (e.error is ApiError) {
        return e.error! as ApiError;
      }
      final data = e.response?.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        if (map['error'] is Map) {
          final errMap = Map<String, dynamic>.from(map['error'] as Map);
          final msg = errMap['message']?.toString();
          if (msg != null && msg.isNotEmpty) return ValidationError(msg);
        }
        if (map['detail'] != null) {
          return ValidationError(map['detail'].toString());
        }
      }
    }
    return UnknownError(e.toString());
  }
}

// ── Provider ─────────────────────────────────────────────────────────────────
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    api: ref.watch(apiClientProvider),
    storage: ref.watch(secureStorageProvider),
  );
});
