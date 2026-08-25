---
name: calservices-websocket
description: >
  WebSocket integration skill for the CalServices Flutter app. Covers
  tracking WS, OTP WS, reconnect logic, exponential backoff, heartbeat,
  and the REST polling fallback. Use when implementing Phase 10 and anywhere
  a WebSocket connection is opened.
---

# CalServices Mobile — WebSocket Skill

## Purpose
Implement correct, resilient WebSocket integration for the CalServices Flutter app.
Port the exact reconnect behavior from the verified web client — do not reinvent it.

## Source of Truth
- PRIMARY: `CalServices_Mobile_Handover_Bible.md` (Section 12)
- SECONDARY (VERIFIED): `frontend/src/api/websocketService.js`

## When to Use
- Implementing live tracking (Phase 10)
- Implementing OTP fast-lane (Phase 3)
- Any WebSocket connection management

## WebSocket Channels (exactly two — do not invent more)
| Channel | URL | Purpose | Auth |
|---------|-----|---------|------|
| Tracking | `wss://customer.caldimservices.online/ws/tracking/{identifier}/?token=<tracking_token>` | Live technician GPS + status | Query param `?token=` |
| OTP fast-lane | `wss://customer.caldimservices.online/ws/auth/otp/` | Instant OTP verification | No auth (pre-login) |

**Auth method:** `?token=` query parameter — NOT a header. This is what the backend expects.

## Reconnect Logic (VERIFIED from web client)
```dart
// Exponential backoff: min(1000 * 1.5^retryCount, 8000) ms
// NOT a 30-second ceiling — the web client maxes at ~8 seconds
Duration _reconnectDelay(int retryCount) {
  final ms = (1000 * math.pow(1.5, retryCount)).toInt();
  return Duration(milliseconds: math.min(ms, 8000));
}
```

## Heartbeat (VERIFIED from web client)
- Send a ping every **25 seconds** to keep the connection alive
- If the server doesn't respond, treat as a disconnect and begin reconnect

## Connection State Model
```dart
enum WsConnectionState {
  connecting,
  connected,
  reconnecting,
  disconnectedFallingBackToRest,
  error,
}
```

## Tracking Hybrid Fallback Pattern
```
WS connected → receive GPS updates via WS
WS disconnects → wait a few seconds for reconnect
Reconnect fails → switch to REST polling:
  GET /api/booking/{identifier}/live-location/
  Poll every 10-15 seconds
WS reconnects → switch back from REST to WS
```

```dart
// features/tracking/data/tracking_repository.dart
Stream<LocationUpdate> trackBooking(String identifier, String token) {
  // 1. Try WS first
  // 2. On disconnect: fall back to REST polling
  // 3. Continue trying WS reconnect with backoff
  // 4. On WS reconnect: switch back from polling to WS
}
```

## App Lifecycle Handling
- App goes background → disconnect WS (save battery)
- App returns to foreground → reconnect WS if tracking screen is active
- Use `WidgetsBindingObserver` to detect lifecycle events

## Network Recovery
- Listen for network connectivity changes (use `connectivity_plus`)
- On network restored → initiate WS reconnect from current backoff state

## OTP Fast-Lane
```
1. Connect to wss://customer.caldimservices.online/ws/auth/otp/
2. Send OTP request over WS
3. Receive immediate verification result via WS message
4. On WS timeout (no response in N seconds) → fall back to REST OTP verify
5. Close WS connection after OTP flow completes
```

## Implementation Template
```dart
// core/websocket/ws_client.dart
class WsClient {
  final String url;
  WebSocket? _socket;
  int _retryCount = 0;
  Timer? _heartbeatTimer;
  Timer? _reconnectTimer;
  WsConnectionState _state = WsConnectionState.connecting;

  void connect() { ... }
  void disconnect() { ... }
  void _onDisconnect() {
    _state = WsConnectionState.reconnecting;
    _scheduleReconnect();
  }
  void _scheduleReconnect() {
    _reconnectTimer = Timer(_reconnectDelay(_retryCount++), connect);
  }
  void _startHeartbeat() {
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      _socket?.add('ping');
    });
  }
}
```

## Common Failure Modes
- Using auth header for WS instead of `?token=` query param → backend expects query param
- Capping backoff at 30 seconds → cap at 8 seconds (matches verified web client)
- No REST fallback when WS is down → implement polling fallback
- Not handling app background/foreground → WS will timeout and not reconnect
- Keeping WS open when tracking screen is not visible → disconnect to save battery
- Inventing a third WebSocket channel → only two exist (tracking + OTP)

## Verification Checklist
- [ ] WS auth via `?token=` query param (not header)
- [ ] Reconnect backoff: `min(1000 * 1.5^n, 8000)` ms
- [ ] Heartbeat every 25 seconds
- [ ] REST polling fallback on tracking WS disconnect
- [ ] App lifecycle: disconnect on background, reconnect on foreground
- [ ] Network recovery: reconnect on network restored
- [ ] OTP fast-lane with REST fallback timeout
- [ ] Only two WS channels (tracking + OTP) — no extras
