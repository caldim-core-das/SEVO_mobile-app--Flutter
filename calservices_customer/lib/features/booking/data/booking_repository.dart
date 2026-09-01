import 'package:decimal/decimal.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/response_normalizer.dart';
import '../domain/booking_models.dart';

/// Repository for booking creation, lifecycle management, and actions.
class BookingRepository {
  BookingRepository({required this.api});

  final ApiClient api;

  // ── Create booking ────────────────────────────────────────────────────────
  Future<Result<Booking>> createBooking({
    required List<CartItem> items,
    required int addressId,
    required String scheduledDate,
    required String scheduledTimeSlot,
    required Decimal totalAmount,
    String? specialInstructions,
    String? contactPhone,
    String? customerName,
    double? latitude,
    double? longitude,
  }) async {
    try {
      assert(items.isNotEmpty, 'Cannot create booking with empty items');
      for (final item in items) {
        assert(item.service.id > 0, 'Service ID must be valid and positive');
        debugPrint(
            '[BookingRepository] Preparing booking item -> ID: ${item.service.id}, title: "${item.service.title}", slug: "${item.service.slug}", qty: ${item.quantity}, price: ${item.unitPrice}');
      }

      final firstItem = items.first;
      final categoryId = firstItem.service.categoryId ?? 18;
      final payload = <String, dynamic>{
        'address_id': addressId,
        'address': addressId,
        'scheduled_date': scheduledDate,
        'preferred_date': scheduledDate,
        'scheduled_time_slot': scheduledTimeSlot,
        'preferred_time_slot': scheduledTimeSlot,
        'service_id': firstItem.service.id,
        'issue_title': firstItem.service.title,
        'service_category': categoryId,
        // The backend's create serializer stores whatever total_amount is
        // submitted directly — it does NOT recompute it from cart_data at
        // create time (that recompute only happens on the list/detail
        // endpoints). Omitting this field is what was making the amount
        // show as 0 right after booking.
        'total_amount': totalAmount.toString(),
        if (contactPhone != null && contactPhone.isNotEmpty) ...{
          'phone': contactPhone,
          'contact_phone': contactPhone,
        },
        if (customerName != null && customerName.isNotEmpty) 'customer_name': customerName,
        if (specialInstructions != null && specialInstructions.isNotEmpty) ...{
          'special_instructions': specialInstructions,
          'description': specialInstructions,
          'notes': specialInstructions,
        },
        // Fixed 2026-08-27: the booking-create call never sent coordinates at
        // all. Confirmed against the live backend that ServiceRequest has its
        // own dedicated latitude/longitude columns (separate from the
        // technician's own lat/lng) which the create serializer accepts and
        // stores directly — without this, every booking's location was
        // silently stored as null, which would break proximity-based vendor
        // allocation, initial map pin placement, and tracking ETA.
        'latitude': ?latitude,
        'longitude': ?longitude,
        'items': items.map((i) => i.toJson()).toList(),
        'cart_data': items
            .map((i) => {
                  'id': i.service.id,
                  'name': i.service.title,
                  'price': i.unitPrice.toDouble(),
                  'quantity': i.quantity,
                  'categoryName': i.service.categoryName ?? '',
                })
            .toList(),
      };

      debugPrint(
          '[BookingRepository] POST /booking/ payload: categoryId=$categoryId, serviceId=${firstItem.service.id}, addressId=$addressId, date=$scheduledDate, slot=$scheduledTimeSlot, itemsCount=${items.length}, totalAmount=$totalAmount');
      final response = await api.post('/booking/', data: payload);
      final createResult = ResponseNormalizer.extract(
        response,
        (data) => Booking.fromJson(
          data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
        ),
      );

      switch (createResult) {
        case Success(:final data):
          // The create endpoint's own response is sparse (id / request_id /
          // payment fields only) — total_amount, items and status are only
          // authoritative from the list/detail endpoints. Fetch the full
          // record so the success screen never shows a stale or zero
          // amount.
          final detailResult = await getBookingDetail(data.id);
          if (detailResult is Success<Booking> &&
              detailResult.data.totalAmount > Decimal.zero) {
            return detailResult;
          }
          // Detail fetch failed or is itself still zero — patch the sparse
          // create response with the client-computed total so the amount
          // shown is never a bare zero.
          if (data.totalAmount <= Decimal.zero) {
            return Success(Booking(
              id: data.id,
              requestId: data.requestId,
              status: data.status,
              totalAmount: totalAmount,
              advanceAmount:
                  data.advanceAmount > Decimal.zero ? data.advanceAmount : totalAmount,
              balanceAmount: data.balanceAmount,
              paymentStatus: data.paymentStatus,
              paymentOrderId: data.paymentOrderId,
              availableActions: data.availableActions,
              items: data.items.isNotEmpty ? data.items : items,
              address: data.address,
              scheduledDate:
                  data.scheduledDate.isEmpty ? scheduledDate : data.scheduledDate,
              scheduledTimeSlot: data.scheduledTimeSlot.isEmpty
                  ? scheduledTimeSlot
                  : data.scheduledTimeSlot,
              specialInstructions: data.specialInstructions ?? specialInstructions,
              technician: data.technician,
              cancellationReason: data.cancellationReason,
              createdAt: data.createdAt,
              trackingIdentifier: data.trackingIdentifier,
            ));
          }
          return createResult;
        case Failure():
          return createResult;
      }
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Get list of customer bookings ─────────────────────────────────────────
  Future<Result<List<Booking>>> getMyBookings({String? statusFilter}) async {
    try {
      final query = <String, dynamic>{};
      if (statusFilter != null && statusFilter.isNotEmpty) {
        query['status'] = statusFilter;
      }

      final response = await api.get('/booking/my-bookings/', queryParameters: query);
      final dynamic body = response.data;

      // 1. Check for envelope error response
      if (body is Map) {
        if (body.containsKey('success') && body['success'] == false) {
          final msg = body['message']?.toString() ?? 'Failed to load bookings.';
          return Failure(ValidationError(msg));
        }
      }

      // 2. Extract list according to proven production contract:
      // Primary: {success: true, data: [ ... ], message: ""}
      // Secondary: [ ... ] or {results: [ ... ]} or {data: {items: [ ... ]}}
      final dynamic listPayload;
      if (body is Map) {
        final d = body['data'];
        if (d is List) {
          listPayload = d;
        } else if (d is Map && d['results'] is List) {
          listPayload = d['results'];
        } else if (d is Map && d['items'] is List) {
          listPayload = d['items'];
        } else if (d is Map && d['bookings'] is List) {
          listPayload = d['bookings'];
        } else if (body['results'] is List) {
          listPayload = body['results'];
        } else if (body['bookings'] is List) {
          listPayload = body['bookings'];
        } else if (body['items'] is List) {
          listPayload = body['items'];
        } else if (d == null && !body.containsKey('data')) {
          return const Failure(ApiContractError(
            endpoint: 'GET /api/booking/my-bookings/',
            expected: 'Object with "data" or "results" list field',
            actual: 'Object without data/results fields',
          ));
        } else if (d == null) {
          listPayload = const [];
        } else {
          listPayload = d;
        }
      } else if (body is List) {
        listPayload = body;
      } else {
        return Failure(ApiContractError(
          endpoint: 'GET /api/booking/my-bookings/',
          expected: 'JSON Object with "data" list or JSON Array',
          actual: '${body.runtimeType}',
        ));
      }

      // 3. Ensure listPayload is strictly a List
      if (listPayload is! List) {
        return Failure(ApiContractError(
          endpoint: 'GET /api/booking/my-bookings/',
          expected: 'data = List',
          actual: 'data = ${listPayload.runtimeType}',
        ));
      }

      // 4. Parse each booking item strictly
      final bookings = <Booking>[];
      for (final item in listPayload) {
        if (item is! Map) {
          return Failure(ApiContractError(
            endpoint: 'GET /api/booking/my-bookings/',
            expected: 'booking item = Map',
            actual: 'booking item = ${item.runtimeType}',
          ));
        }
        bookings.add(Booking.fromJson(Map<String, dynamic>.from(item)));
      }

      return Success(bookings);
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Get single booking detail ─────────────────────────────────────────────
  Future<Result<Booking>> getBookingDetail(int id) async {
    try {
      // 1. Live authenticated backend returns customer bookings on /booking/my-bookings/
      final listResult = await getMyBookings();
      if (listResult is Success<List<Booking>>) {
        final match = listResult.data.where((b) => b.id == id).firstOrNull;
        if (match != null) {
          return Success(match);
        }
      }

      // 2. Direct endpoint fallback
      final response = await api.get('/booking/$id/');
      return ResponseNormalizer.extract(
        response,
        (data) {
          final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
          final inner = map['booking'] is Map
              ? Map<String, dynamic>.from(map['booking'] as Map)
              : (map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map);
          return Booking.fromJson(inner);
        },
      );
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Cancel booking ────────────────────────────────────────────────────────
  Future<Result<Booking>> cancelBooking({
    required int id,
    required String reason,
  }) async {
    try {
      final response = await api.post(
        '/booking/$id/cancel/',
        data: {'reason': reason},
      );
      return ResponseNormalizer.extract(
        response,
        (data) {
          final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
          final inner = map['booking'] is Map
              ? Map<String, dynamic>.from(map['booking'] as Map)
              : (map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map);
          return Booking.fromJson(inner);
        },
      );
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  // ── Reschedule booking ────────────────────────────────────────────────────
  Future<Result<Booking>> rescheduleBooking({
    required int id,
    required String date,
    required String slot,
  }) async {
    try {
      final response = await api.post(
        '/customer/reschedules/create/',
        data: {
          'booking_id': id,
          'preferred_date': date,
          'preferred_slot': slot,
        },
      );
      return ResponseNormalizer.extract(
        response,
        (data) {
          final map = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
          final inner = map['booking'] is Map
              ? Map<String, dynamic>.from(map['booking'] as Map)
              : (map['data'] is Map ? Map<String, dynamic>.from(map['data'] as Map) : map);
          return Booking.fromJson(inner);
        },
      );
    } on Exception catch (e) {
      return Failure(_toError(e));
    }
  }

  ApiError _toError(Object e) {
    if (e is ApiError) return e;
    if (e is DioException && e.error is ApiError) {
      return e.error! as ApiError;
    }
    return UnknownError(e.toString());
  }
}

// ── Provider ─────────────────────────────────────────────────────────────────
final bookingRepositoryProvider = Provider<BookingRepository>((ref) {
  return BookingRepository(api: ref.watch(apiClientProvider));
});
