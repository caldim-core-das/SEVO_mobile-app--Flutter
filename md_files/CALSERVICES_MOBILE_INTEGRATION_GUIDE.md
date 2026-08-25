# CALSERVICES — FLUTTER MOBILE INTEGRATION GUIDE

**Target Application:** `calservices_customer` (Flutter Android / iOS)  
**Authoritative Backend:** Production CalServices VPS (`customer.caldimservices.online`)  
**Purpose:** Precise, concrete guidance for the Flutter developer to integrate against the existing production backend without guessing endpoints, parameters, or JSON structures.

---

## 1. NETWORK CLIENT CONFIGURATION (DIO / HTTP)

### 1.1 Base Configuration Constants
```dart
class AppConfig {
  static const String apiBaseUrl = 'https://customer.caldimservices.online/api';
  static const String wsBaseUrl = 'wss://customer.caldimservices.online/ws';
  static const String mediaOrigin = 'https://customer.caldimservices.online/media';
  static const String mockupsOrigin = 'https://customer.caldimservices.online/mockups';
  
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
```

---

### 1.2 Auth Interceptor & Token Management
```dart
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthInterceptor extends Interceptor {
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Dio _dio;
  bool _isRefreshing = false;

  AuthInterceptor(this._dio);

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await _storage.read(key: 'access_token');
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    options.headers['Accept'] = 'application/json';
    return handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    // ONLY attempt refresh on 401 Unauthorized, excluding auth endpoints themselves
    final path = err.requestOptions.path;
    final isAuthPath = path.contains('/auth/customer/otp') || 
                       path.contains('/auth/login') || 
                       path.contains('/auth/refresh');

    if (err.response?.statusCode == 401 && !isAuthPath && !_isRefreshing) {
      _isRefreshing = true;
      try {
        final refreshToken = await _storage.read(key: 'refresh_token');
        if (refreshToken != null && refreshToken.isNotEmpty) {
          final refreshResponse = await _dio.post(
            '${AppConfig.apiBaseUrl}/auth/refresh/',
            data: {'refresh': refreshToken},
            options: Options(headers: {'Authorization': 'Bearer $refreshToken'}),
          );

          if (refreshResponse.statusCode == 200 && refreshResponse.data['access'] != null) {
            final newAccessToken = refreshResponse.data['access'];
            final newRefreshToken = refreshResponse.data['refresh'] ?? refreshToken;
            
            await _storage.write(key: 'access_token', value: newAccessToken);
            await _storage.write(key: 'refresh_token', value: newRefreshToken);
            
            // Replay original failed request with new access token
            final options = err.requestOptions;
            options.headers['Authorization'] = 'Bearer $newAccessToken';
            final retryResponse = await _dio.fetch(options);
            _isRefreshing = false;
            return handler.resolve(retryResponse);
          }
        }
      } catch (refreshErr) {
        // Refresh token has expired — trigger user logout
        await _storage.deleteAll();
        // Dispatch session expired event to AuthBloc / Riverpod
      } finally {
        _isRefreshing = false;
      }
    }
    return handler.next(err);
  }
}
```

---

## 2. IMAGE URL RESOLUTION HELPER

To prevent 404 images from causing decoding crashes in `CachedNetworkImage`, use the following resolution helper:

```dart
class ImageUrlHelper {
  static final Map<String, String> _vegetableMockups = {
    'beetroot': '/mockups/veg/beetroot.jpg',
    'tomato': '/mockups/veg_tomato.png',
    'onion': '/mockups/veg/onion.jpg',
    'potato': '/mockups/veg/potato.jpg',
    'coriander': '/mockups/veg_coriander.png',
    'garlic': '/mockups/veg/garlic.jpg',
    'ginger': '/mockups/veg_ginger.png',
    'amla': '/mockups/veg/amla.jpg',
    'chilli': '/mockups/veg/green_chilli.jpg',
    'capsicum': '/mockups/veg_capsicum_green.png',
    'cucumber': '/mockups/veg/cucumber.jpg',
    'brinjal': '/mockups/veg_brinjal.png',
    'bhindi': '/mockups/veg_bhindi.png',
    'curry': '/mockups/veg/curry_leaves.jpg',
    'carrot': '/mockups/veg_coriander.png',
    'lemon': '/mockups/veg_lemon.png',
    'mushroom': '/mockups/veg_mushroom.png',
    'peas': '/mockups/veg/peas.jpg',
    'cabbage': '/mockups/veg/cabbage.jpg',
    'cauliflower': '/mockups/veg/cauliflower.jpg',
  };

  static String resolve(String? rawUrl, {String? itemName, String? fallback}) {
    if (rawUrl != null && rawUrl.trim().isNotEmpty) {
      final clean = rawUrl.trim();
      if (clean.startsWith('http://') || clean.startsWith('https://')) {
        return clean;
      }
      if (clean.startsWith('/mockups/')) {
        return '${AppConfig.mockupsOrigin}${clean.replaceFirst('/mockups', '')}';
      }
      if (clean.startsWith('/media/')) {
        return '${AppConfig.mediaOrigin}${clean.replaceFirst('/media', '')}';
      }
    }

    // Name-based vegetable fallback
    if (itemName != null && itemName.isNotEmpty) {
      final lowerName = itemName.toLowerCase();
      for (final entry in _vegetableMockups.entries) {
        if (lowerName.contains(entry.key)) {
          return '${AppConfig.mockupsOrigin}${entry.value.replaceFirst('/mockups', '')}';
        }
      }
    }

    return fallback ?? 'https://customer.caldimservices.online/mockups/vegetables_realistic.png';
  }
}
```

---

## 3. CANONICAL DART MODELS

### 3.1 User Profile Model
```dart
class UserProfile {
  final int id;
  final String username;
  final String email;
  final String phone;
  final String fullName;
  final String role;
  final String? avatarUrl;

  UserProfile({
    required this.id,
    required this.username,
    required this.email,
    required this.phone,
    required this.fullName,
    required this.role,
    this.avatarUrl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    // Robust parsing for String vs Integer id mismatch
    final rawId = json['id'];
    final parsedId = (rawId is int)
        ? rawId
        : int.tryParse(rawId?.toString() ?? '') ?? (json['customer_id'] as int? ?? 0);

    final firstName = json['first_name'] as String? ?? '';
    final lastName = json['last_name'] as String? ?? '';
    final fullName = '$firstName $lastName'.trim().isNotEmpty
        ? '$firstName $lastName'.trim()
        : (json['full_name'] as String? ?? json['username'] as String? ?? '');

    return UserProfile(
      id: parsedId,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      phone: json['phone'] as String? ?? json['mobile_number'] as String? ?? '',
      fullName: fullName,
      role: json['role'] as String? ?? 'customer',
      avatarUrl: json['avatar_url'] as String?,
    );
  }
}
```

---

### 3.2 Booking Model
```dart
class Booking {
  final int id;
  final String requestId;
  final String customerName;
  final String phone;
  final String email;
  final String serviceCategory;
  final String serviceCategoryDisplay;
  final String issueTitle;
  final String description;
  final String address;
  final String preferredDate;
  final String preferredTime;
  final String status;
  final String statusDisplay;
  final String paymentStatus;
  final String paymentMethod;
  final double totalAmount;
  final List<CartItem> cartItems;
  final Technician? technician;
  final String? startOtp;
  final String? trackingToken;
  final AvailableActions availableActions;
  final DateTime createdAt;

  Booking({
    required this.id,
    required this.requestId,
    required this.customerName,
    required this.phone,
    required this.email,
    required this.serviceCategory,
    required this.serviceCategoryDisplay,
    required this.issueTitle,
    required this.description,
    required this.address,
    required this.preferredDate,
    required this.preferredTime,
    required this.status,
    required this.statusDisplay,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.totalAmount,
    required this.cartItems,
    this.technician,
    this.startOtp,
    this.trackingToken,
    required this.availableActions,
    required this.createdAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) {
    var rawCart = json['cart_data'];
    List<CartItem> items = [];
    if (rawCart is List) {
      items = rawCart.map((i) => CartItem.fromJson(i as Map<String, dynamic>)).toList();
    }

    return Booking(
      id: json['id'] as int? ?? 0,
      requestId: json['request_id'] as String? ?? '',
      customerName: json['customer_name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      serviceCategory: json['service_category'] as String? ?? '',
      serviceCategoryDisplay: json['service_category_display'] as String? ?? '',
      issueTitle: json['issue_title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      address: json['address'] as String? ?? '',
      preferredDate: json['preferred_date'] as String? ?? '',
      preferredTime: json['preferred_time'] as String? ?? '',
      status: json['status'] as String? ?? 'new_request',
      statusDisplay: json['status_display'] as String? ?? 'New Request',
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      paymentMethod: json['payment_method'] as String? ?? 'COD',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
      cartItems: items,
      technician: json['technician'] != null ? Technician.fromJson(json['technician']) : null,
      startOtp: json['start_otp'] as String?,
      trackingToken: json['tracking_token'] as String?,
      availableActions: AvailableActions.fromJson(json['available_actions'] as Map<String, dynamic>? ?? {}),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

class AvailableActions {
  final bool canCancel;
  final bool canReschedule;
  final bool canTrack;
  final bool canRetryPayment;
  final bool canDownloadInvoice;
  final bool canRaiseComplaint;

  AvailableActions({
    required this.canCancel,
    required this.canReschedule,
    required this.canTrack,
    required this.canRetryPayment,
    required this.canDownloadInvoice,
    required this.canRaiseComplaint,
  });

  factory AvailableActions.fromJson(Map<String, dynamic> json) {
    return AvailableActions(
      canCancel: json['can_cancel'] as bool? ?? false,
      canReschedule: json['can_reschedule'] as bool? ?? false,
      canTrack: json['can_track'] as bool? ?? false,
      canRetryPayment: json['can_retry_payment'] as bool? ?? false,
      canDownloadInvoice: json['can_download_invoice'] as bool? ?? false,
      canRaiseComplaint: json['can_raise_complaint'] as bool? ?? false,
    );
  }
}
```

---

## 4. RAZORPAY INTEGRATION GUIDANCE

```dart
import 'package:razorpay_flutter/razorpay_flutter.dart';

void openRazorpayCheckout({
  required String orderId,
  required int amountInPaise, // e.g. 49800
  required String customerName,
  required String email,
  required String phone,
  required String razorpayKey,
}) {
  final Razorpay razorpay = Razorpay();

  final options = {
    'key': razorpayKey,
    'amount': amountInPaise, // DO NOT MULTIPLY BY 100 — backend already sends Paise!
    'name': 'CalServices',
    'order_id': orderId,
    'description': 'Service Booking Payment',
    'prefill': {
      'contact': phone,
      'email': email,
    },
    'theme': {
      'color': '#4F46E5',
    }
  };

  razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (PaymentSuccessResponse response) {
    // Payment verified via gateway. Server-to-server webhook authoritatively updates DB.
  });

  razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse response) {
    // Show failure UI with retry button
  });

  razorpay.open(options);
}
```

---

## 5. WEBSOCKET REAL-TIME TRACKING CLIENT

```dart
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

class LiveTrackingClient {
  WebSocketChannel? _channel;

  void connect({
    required String bookingRequestId,
    required String trackingToken,
    required Function(Map<String, dynamic>) onLocationUpdate,
    required Function(Map<String, dynamic>) onInitialState,
  }) {
    final uri = Uri.parse(
      '${AppConfig.wsBaseUrl}/tracking/$bookingRequestId/?token=$trackingToken',
    );

    _channel = WebSocketChannel.connect(uri);

    _channel!.stream.listen(
      (message) {
        final decoded = jsonDecode(message as String) as Map<String, dynamic>;
        final event = decoded['event'] as String?;

        if (event == 'initial_state') {
          onInitialState(decoded['data'] as Map<String, dynamic>);
        } else if (event == 'technician_location_updated') {
          onLocationUpdate(decoded['data'] as Map<String, dynamic>);
        }
      },
      onError: (error) {
        // Fallback to HTTP polling
      },
      onDone: () {
        // Handle disconnect / reconnect
      },
    );
  }

  void sendPing() {
    _channel?.sink.add(jsonEncode({'action': 'ping'}));
  }

  void disconnect() {
    _channel?.sink.close();
  }
}
```
