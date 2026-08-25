/// Environment configuration for CalServices Customer app.
///
/// IMPORTANT: These are the authoritative production URLs.
/// Never use localhost, 127.0.0.1, or the legacy /Caltrack configuration.
library;

class Env {
  Env._();

  // ── Production API (authoritative per Handover Bible §3) ──
  static const String apiBaseUrl =
      'https://customer.caldimservices.online/api';

  // ── Production Media / Assets base origin ──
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
