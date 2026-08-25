import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../config/env.dart';
import '../../../core/network/api_client.dart';
import '../domain/tracking_models.dart';

/// Service managing WebSocket connection with heartbeat, backoff, and REST polling fallback.
class TrackingNotifier extends FamilyNotifier<TrackingUpdate, String> {
  WebSocketChannel? _channel;
  StreamSubscription? _channelSub;
  Timer? _heartbeatTimer;
  Timer? _pollingTimer;
  Timer? _reconnectTimer;

  int _reconnectAttempts = 0;
  bool _isDisposed = false;

  @override
  TrackingUpdate build(String arg) {
    _isDisposed = false;
    _reconnectAttempts = 0;

    ref.onDispose(() {
      _isDisposed = true;
      _cleanupAll();
    });

    // Start WebSocket connection
    _connectWebSocket(arg);

    return TrackingUpdate.initial();
  }

  ApiClient get _api => ref.read(apiClientProvider);

  // ── 1. WebSocket Connection ───────────────────────────────────────────────
  void _connectWebSocket(String identifier) {
    if (_isDisposed) return;

    final baseWs = '${Env.wsBaseUrl}/tracking/$identifier/';
    final wsUri = Uri.parse(baseWs);

    try {
      debugPrint('[Tracking WS] Connecting to $wsUri...');
      _channel = WebSocketChannel.connect(wsUri);

      _channelSub = _channel!.stream.listen(
        (message) {
          _reconnectAttempts = 0; // Reset on successful message
          _handleWsMessage(message);
        },
        onError: (error) {
          debugPrint('[Tracking WS] Error: $error');
          _scheduleReconnect(identifier);
        },
        onDone: () {
          debugPrint('[Tracking WS] Connection closed');
          _scheduleReconnect(identifier);
        },
      );

      _startHeartbeat();
    } catch (e) {
      debugPrint('[Tracking WS] Connect failed: $e');
      _scheduleReconnect(identifier);
    }
  }

  void _handleWsMessage(dynamic raw) {
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is! Map) return;
      final map = Map<String, dynamic>.from(decoded);
      final type = map['type']?.toString();

      if (type == 'pong' || type == 'heartbeat_ack') {
        return; // Heartbeat response
      }

      state = TrackingUpdate.fromJson(map, isWs: true);
    } catch (e) {
      debugPrint('[Tracking WS] Failed to parse message: $e');
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      if (_channel != null && !_isDisposed) {
        try {
          _channel!.sink.add(jsonEncode({'type': 'ping', 'timestamp': DateTime.now().toIso8601String()}));
        } catch (_) {}
      }
    });
  }

  // ── 2. Exponential Reconnect & REST Fallback ──────────────────────────────
  void _scheduleReconnect(String identifier) {
    if (_isDisposed) return;
    _cleanupWs();

    _reconnectAttempts++;
    if (_reconnectAttempts > 3) {
      debugPrint('[Tracking WS] 3 reconnect failures — switching to REST Polling Fallback');
      _startRestPolling(identifier);
      return;
    }

    final delaySeconds = (1 << (_reconnectAttempts - 1)).clamp(1, 8);
    debugPrint('[Tracking WS] Reconnecting in ${delaySeconds}s (attempt $_reconnectAttempts)...');

    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(Duration(seconds: delaySeconds), () {
      _connectWebSocket(identifier);
    });
  }

  // ── 3. REST Polling Fallback ──────────────────────────────────────────────
  void _startRestPolling(String identifier) {
    _pollingTimer?.cancel();
    _pollOnce(identifier);

    // Poll every 4 seconds per Handover Bible specifications
    _pollingTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _pollOnce(identifier);
    });
  }

  Future<void> _pollOnce(String identifier) async {
    if (_isDisposed) return;
    try {
      final response = await _api.get('/booking/$identifier/live-location/');
      final data = response.data;
      if (data is Map) {
        final map = Map<String, dynamic>.from(data);
        final inner = map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map;
        state = TrackingUpdate.fromJson(inner, isWs: false);
      }
    } catch (e) {
      debugPrint('[Tracking REST] Polling error: $e');
    }
  }

  void _cleanupWs() {
    _heartbeatTimer?.cancel();
    _channelSub?.cancel();
    _channel?.sink.close();
    _channel = null;
    _channelSub = null;
  }

  void _cleanupAll() {
    _cleanupWs();
    _pollingTimer?.cancel();
    _reconnectTimer?.cancel();
  }
}

// ── Provider ─────────────────────────────────────────────────────────────────
final trackingProvider =
    NotifierProvider.family<TrackingNotifier, TrackingUpdate, String>(
  TrackingNotifier.new,
);
