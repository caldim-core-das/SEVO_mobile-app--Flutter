import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:equatable/equatable.dart';

import '../../../core/network/response_normalizer.dart';
import '../../../core/utils/image_url_helper.dart';
import '../../addresses/domain/address_models.dart';
import '../../catalog/domain/catalog_models.dart';

/// Single item in the customer's cart.
class CartItem extends Equatable {
  const CartItem({
    required this.service,
    this.quantity = 1,
    this.customNotes,
  });

  final ServiceItem service;
  final int quantity;
  final String? customNotes;

  Decimal get unitPrice => service.effectivePrice;
  Decimal get totalPrice => unitPrice * Decimal.fromInt(quantity);

  CartItem copyWith({
    ServiceItem? service,
    int? quantity,
    String? customNotes,
  }) =>
      CartItem(
        service: service ?? this.service,
        quantity: quantity ?? this.quantity,
        customNotes: customNotes ?? this.customNotes,
      );

  Map<String, dynamic> toJson() => {
        'service_id': service.id,
        'service_slug': service.slug,
        'service_title': service.title,
        'quantity': quantity,
        'unit_price': unitPrice.toString(),
        'total_price': totalPrice.toString(),
        if (customNotes != null) 'notes': customNotes,
      };

  Map<String, dynamic> toStorageJson() => {
        'service': service.toJson(),
        'quantity': quantity,
        if (customNotes != null) 'custom_notes': customNotes,
      };

  factory CartItem.fromStorageJson(Map<String, dynamic> json) {
    final rawSrv = json['service'];
    final Map<String, dynamic> srvMap;
    if (rawSrv is Map) {
      srvMap = Map<String, dynamic>.from(rawSrv);
    } else {
      srvMap = {
        'id': json['service_id'] ?? json['id'] ?? 1,
        'title': json['title'] ?? json['service_title'] ?? 'Service',
        'slug': json['slug'] ?? json['service_slug'] ?? 'service',
        'price': json['price'] ?? json['unit_price'] ?? '0',
        if (json['unit'] != null) 'unit': json['unit'],
      };
    }
    return CartItem(
      service: ServiceItem.fromJson(srvMap),
      quantity: parseInt(json['quantity'], fallback: 1),
      customNotes: json['custom_notes']?.toString() ?? json['notes']?.toString(),
    );
  }

  @override
  List<Object?> get props => [service, quantity, customNotes];
}

/// Information about assigned service professional.
class TechnicianInfo extends Equatable {
  const TechnicianInfo({
    required this.id,
    required this.name,
    this.phone,
    this.profilePictureUrl,
    this.rating,
    this.completedJobsCount,
    this.currentLatitude,
    this.currentLongitude,
    this.trackingToken,
  });

  final int id;
  final String name;
  final String? phone;
  final String? profilePictureUrl;
  // Fixed 2026-08-27: rating/completedJobsCount previously defaulted to a
  // hardcoded 4.9 / 0 whenever the backend omitted them, so every
  // technician looked identically "4.9 stars" regardless of reality.
  // Nullable now — the UI shows these only when the backend actually sent
  // them, instead of inventing a rating no customer gave.
  final double? rating;
  final int? completedJobsCount;
  final double? currentLatitude;
  final double? currentLongitude;
  final String? trackingToken;

  factory TechnicianInfo.fromJson(Map<String, dynamic> json) {
    return TechnicianInfo(
      id: parseInt(json['id']),
      name: (json['name'] ?? json['full_name'] ?? 'Assigned Professional').toString(),
      phone: json['phone']?.toString() ?? json['phone_number']?.toString(),
      profilePictureUrl: ImageUrlHelper.resolve(
        json['profile_picture']?.toString() ?? json['avatar']?.toString(),
      ),
      rating: parseDoubleOrNull(json['rating']),
      completedJobsCount: parseIntOrNull(json['completed_jobs_count']),
      currentLatitude: parseDoubleOrNull(json['latitude'] ?? json['current_lat']),
      currentLongitude: parseDoubleOrNull(json['longitude'] ?? json['current_lng']),
      trackingToken: json['tracking_token']?.toString() ?? json['token']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        if (phone != null) 'phone': phone,
        if (profilePictureUrl != null) 'profile_picture': profilePictureUrl,
        if (rating != null) 'rating': rating,
        if (completedJobsCount != null) 'completed_jobs_count': completedJobsCount,
        if (currentLatitude != null) 'latitude': currentLatitude,
        if (currentLongitude != null) 'longitude': currentLongitude,
        if (trackingToken != null) 'tracking_token': trackingToken,
      };

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        profilePictureUrl,
        rating,
        completedJobsCount,
        currentLatitude,
        currentLongitude,
        trackingToken,
      ];
}

/// Full Booking / Service Request model driven by `available_actions`.
class Booking extends Equatable {
  const Booking({
    required this.id,
    required this.requestId,
    required this.status,
    required this.totalAmount,
    required this.advanceAmount,
    required this.balanceAmount,
    this.paymentStatus = 'pending',
    this.paymentOrderId,
    this.availableActions = const [],
    this.items = const [],
    this.address,
    required this.scheduledDate,
    required this.scheduledTimeSlot,
    this.specialInstructions,
    this.technician,
    this.cancellationReason,
    this.createdAt,
    this.trackingIdentifier,
  });

  final int id;
  final String requestId; // e.g. "CAL-20260822-104"
  final String status; // 'new_request' | 'confirmed' | 'assigned' | 'in_progress' | 'completed' | 'cancelled' | 'refund_requested'
  final Decimal totalAmount;
  final Decimal advanceAmount;
  final Decimal balanceAmount;
  final String paymentStatus; // 'pending' | 'partially_paid' | 'paid' | 'refunded'
  final String? paymentOrderId; // Razorpay order ID
  final List<String> availableActions; // 'cancel', 'reschedule', 'pay_advance', 'pay_balance', 'track', 'rate'
  final List<CartItem> items;
  final Address? address;
  final String scheduledDate;
  final String scheduledTimeSlot;
  final String? specialInstructions;
  final TechnicianInfo? technician;
  final String? cancellationReason;
  final DateTime? createdAt;
  final String? trackingIdentifier;

  // Action helpers driven strictly by available_actions
  bool get canCancel => availableActions.contains('cancel');
  bool get canReschedule => availableActions.contains('reschedule');
  bool get canPayAdvance => availableActions.contains('pay_advance');
  bool get canPayBalance => availableActions.contains('pay_balance');
  bool get canTrack => availableActions.contains('track') || technician != null;
  bool get canRate => availableActions.contains('rate') || status == 'completed';

  bool get isUpcoming =>
      status == 'new_request' ||
      status == 'confirmed' ||
      status == 'assigned' ||
      status == 'in_progress';
  bool get isCompleted => status == 'completed';

  /// Whether this booking is a grocery-supply order rather than a scheduled
  /// service (AC, electrician, plumbing, cleaning, etc). Derived from the
  /// items actually on the booking (via ServiceItem.flowType, which itself
  /// comes from the live catalog's categoryId) — never hardcoded per
  /// booking, so it stays correct however many item types a booking has.
  /// A booking with no items resolves to "service" (the more common case
  /// for a single scheduled visit that may not echo back cart items).
  bool get isGroceryBooking =>
      items.isNotEmpty &&
      items.every((i) => i.service.flowType == CatalogFlowType.grocery);
  bool get isCancelled => status == 'cancelled';

  factory Booking.fromJson(Map<String, dynamic> json) {
    // 1. Extract available_actions strictly according to Django DRF & Web reference
    final List<dynamic> rawActions;
    final actionsObj = json['available_actions'] ?? json['actions'];
    if (actionsObj is List) {
      rawActions = actionsObj;
    } else if (actionsObj is Map) {
      // Map format from get_customer_available_actions(): {"can_cancel": true, "can_reschedule": false}
      rawActions = actionsObj.entries
          .where((e) => e.value == true || e.value == 'true' || e.value == 1)
          .map((e) => e.key.replaceFirst(RegExp(r'^can_'), ''))
          .toList();
    } else if (actionsObj is String) {
      rawActions = actionsObj.split(',').map((s) => s.trim()).toList();
    } else {
      rawActions = const [];
    }

    // 2. Extract items / services / cart_items / cart_data safely
    final List<dynamic> rawItems = [];
    final itemsObj = json['items'];
    final servicesObj = json['services'] ?? json['service'];
    final cartItemsObj = json['cart_items'] ?? json['cart_data'];

    if (itemsObj is List) {
      rawItems.addAll(itemsObj);
    } else if (itemsObj is Map) {
      if (itemsObj['results'] is List) {
        rawItems.addAll(itemsObj['results'] as List);
      } else if (itemsObj['items'] is List) {
        rawItems.addAll(itemsObj['items'] as List);
      } else {
        rawItems.add(itemsObj);
      }
    }

    if (cartItemsObj is List) {
      rawItems.addAll(cartItemsObj);
    } else if (cartItemsObj is String && cartItemsObj.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(cartItemsObj);
        if (decoded is List) {
          rawItems.addAll(decoded);
        } else if (decoded is Map) {
          rawItems.add(decoded);
        }
      } catch (_) {}
    }

    if (servicesObj is List) {
      rawItems.addAll(servicesObj);
    } else if (servicesObj is Map && rawItems.isEmpty) {
      if (servicesObj['results'] is List) {
        rawItems.addAll(servicesObj['results'] as List);
      } else {
        rawItems.add(servicesObj);
      }
    }

    // Fixed 2026-08-27: this previously fell back to a hardcoded ₹599 when
    // none of total_amount/total/price were present — silently showing a
    // fake bill amount instead of reflecting what was actually charged.
    // Falls back to 0 now, which reads honestly as "amount unavailable"
    // rather than a plausible-looking wrong number.
    final total = parseMoney(
      json['total_amount'] ?? json['total'] ?? json['price'] ?? 0,
    );
    final advance = parseMoneyOrNull(json['advance_amount'] ?? json['advance']) ??
        (total * Decimal.parse('0.2'));
    final balance = parseMoneyOrNull(json['balance_amount'] ?? json['balance']) ??
        (total - advance);

    var parsedItems = rawItems.whereType<Map>().map((itemJson) {
      final itemMap = Map<String, dynamic>.from(itemJson);
      final serviceJson = itemMap['service'] is Map
          ? Map<String, dynamic>.from(itemMap['service'] as Map)
          : itemMap;
      return CartItem(
        service: ServiceItem.fromJson(serviceJson),
        quantity: parseInt(itemMap['quantity'] ?? itemMap['qty'], fallback: 1),
        customNotes: itemMap['notes']?.toString() ?? itemMap['custom_notes']?.toString(),
      );
    }).toList();

    // If items list is empty, but booking has top-level service metadata (DRF single-service booking shape)
    if (parsedItems.isEmpty && (json['service_id'] != null || json['issue_title'] != null || json['service_name'] != null)) {
      parsedItems = [
        CartItem(
          service: ServiceItem(
            id: parseInt(json['service_id'] ?? json['id']),
            categoryId: parseIntOrNull(json['service_category'] ?? json['category_id']),
            title: (json['issue_title'] ?? json['service_name'] ?? json['title'] ?? 'Service').toString(),
            slug: (json['service_slug'] ?? json['slug'] ?? 'service').toString(),
            price: total,
            durationMinutes: parseInt(json['duration_minutes'] ?? json['duration'], fallback: 60),
          ),
          quantity: 1,
          customNotes: json['special_instructions']?.toString(),
        ),
      ];
    }

    return Booking(
      id: parseInt(json['id']),
      requestId: (json['request_id'] ?? json['booking_id'] ?? json['code'] ?? 'CAL-${json['id']}').toString(),
      status: (json['status'] ?? 'new_request').toString().toLowerCase(),
      totalAmount: total,
      advanceAmount: advance,
      balanceAmount: balance,
      paymentStatus: (json['payment_status'] ?? 'pending').toString().toLowerCase(),
      paymentOrderId: json['payment_order_id']?.toString() ?? json['razorpay_order_id']?.toString(),
      availableActions: rawActions.map((a) => a.toString().toLowerCase()).toList(),
      items: parsedItems,
      address: json['address'] is Map
          ? Address.fromJson(Map<String, dynamic>.from(json['address'] as Map))
          : (json['address'] != null && json['address'].toString().trim().isNotEmpty
              ? Address(
                  id: 0,
                  addressType: 'delivery',
                  addressLine1: json['address'].toString(),
                  city: 'Hosur',
                  state: 'Tamil Nadu',
                  postalCode: '635109',
                )
              : null),
      scheduledDate: (json['scheduled_date'] ?? json['date'] ?? json['preferred_date'] ?? '').toString(),
      scheduledTimeSlot: (json['scheduled_time_slot'] ?? json['time_slot'] ?? json['preferred_time_slot'] ?? json['slot'] ?? '').toString(),
      specialInstructions: json['special_instructions']?.toString() ?? json['notes']?.toString() ?? json['description']?.toString(),
      technician: json['technician'] is Map
          ? TechnicianInfo.fromJson(Map<String, dynamic>.from(json['technician'] as Map))
          : null,
      cancellationReason: json['cancellation_reason']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      trackingIdentifier: json['tracking_identifier']?.toString() ??
          json['tracking_token']?.toString() ??
          json['identifier']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'request_id': requestId,
        'status': status,
        'total_amount': totalAmount.toString(),
        'advance_amount': advanceAmount.toString(),
        'balance_amount': balanceAmount.toString(),
        'payment_status': paymentStatus,
        if (paymentOrderId != null) 'payment_order_id': paymentOrderId,
        'available_actions': availableActions,
        'items': items.map((i) => i.toJson()).toList(),
        if (address != null) 'address': address!.toJson(),
        'scheduled_date': scheduledDate,
        'scheduled_time_slot': scheduledTimeSlot,
        if (specialInstructions != null) 'special_instructions': specialInstructions,
        if (technician != null) 'technician': technician!.toJson(),
        if (cancellationReason != null) 'cancellation_reason': cancellationReason,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
        if (trackingIdentifier != null) 'tracking_identifier': trackingIdentifier,
      };

  @override
  List<Object?> get props => [
        id,
        requestId,
        status,
        totalAmount,
        advanceAmount,
        balanceAmount,
        paymentStatus,
        paymentOrderId,
        availableActions,
        items,
        address,
        scheduledDate,
        scheduledTimeSlot,
        specialInstructions,
        technician,
        cancellationReason,
        createdAt,
        trackingIdentifier,
      ];
}
