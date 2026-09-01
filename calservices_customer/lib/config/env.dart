/// Environment configuration for CalServices Customer app.
///
/// IMPORTANT: These are the authoritative production URLs.
/// Never use localhost, 127.0.0.1, or the legacy /Caltrack configuration.
library;

class Env {
  Env._();

  // ── Production Media / Assets base origin ──
  // NOTE: ApiClient builds every API request from [mediaBaseUrl] + '/api/<path>'
  // (see ApiClient._normalizePath). This is the ONLY base URL actually used
  // for network calls. A previous `apiBaseUrl` constant duplicating this
  // value was removed (2026-08-26) because it was never referenced by
  // ApiClient and only invited the two to drift out of sync.
  static const String mediaBaseUrl =
      'https://customer.caldimservices.online';

  // ── Production WebSocket base (authoritative per Handover Bible §3) ──
  static const String wsBaseUrl =
      'wss://customer.caldimservices.online/ws';

  // ── WebSocket channel paths ──
  /// Tracking channel: append `/{identifier}/?token=<tracking_token>`
  static const String wsTrackingPath = '/ws/tracking';

  /// OTP fast-lane channel
  static const String wsOtpPath = '/ws/auth/otp/';

  // ── App metadata ──
  static const String appName = 'CalServices';
  static const String appVersion = '1.0.0';

  // ── Payment Gateway ──
  static const String defaultRazorpayKeyId = 'rzp_live_caldimservices';

  // ── Token storage keys ──
  static const String keyAccessToken = 'cal_access_token';
  static const String keyRefreshToken = 'cal_refresh_token';
  static const String keyUserJson = 'cal_user_json';
}
