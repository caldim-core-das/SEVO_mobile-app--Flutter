import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../addresses/domain/address_notifier.dart';
import '../../auth/domain/auth_notifier.dart';
import '../../logistics/domain/logistics_models.dart';
import '../data/booking_repository.dart';
import 'booking_models.dart';
import 'cart_notifier.dart';

/// Provider for list of customer bookings filtered by status ('active', 'completed', or null).
final myBookingsProvider =
    FutureProvider.family<List<Booking>, String?>((ref, statusFilter) async {
  final repo = ref.watch(bookingRepositoryProvider);
  final result = await repo.getMyBookings(statusFilter: statusFilter);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Provider for a single booking detail.
///
/// Fixed 2026-08-27: this previously returned a stale cached [Booking] from
/// `bookingActionControllerProvider` (whatever snapshot was left over from
/// the last create/cancel/reschedule call) or from `myBookingsProvider`'s
/// cached list, UNCONDITIONALLY and BEFORE ever attempting a live fetch.
/// That meant the detail screen — and even its own "Refresh" button, which
/// just calls `ref.refresh(bookingDetailProvider(id))` — could show a status
/// that had been stale for hours while the bookings list (which fetches
/// fresh) correctly showed the booking's real, current status. Always fetch
/// live now; `BookingDetailScreen`'s `initialBooking` param already handles
/// instant-paint UX from whatever the caller navigated with.
final bookingDetailProvider =
    FutureProvider.family<Booking, int>((ref, id) async {
  final repo = ref.watch(bookingRepositoryProvider);
  final result = await repo.getBookingDetail(id);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Controller handling booking operations (create, cancel, reschedule).
class BookingActionController extends Notifier<AsyncValue<Booking?>> {
  @override
  AsyncValue<Booking?> build() => const AsyncValue.data(null);

  BookingRepository get _repo => ref.read(bookingRepositoryProvider);

  // ── Place new booking ─────────────────────────────────────────────────────
  Future<({String? error, Booking? booking})> createBooking({
    List<CartItem>? customItems,
    required String date,
    required TimeSlot slot,
    required Decimal totalAmount,
    String? specialInstructions,
    String? contactPhone,
  }) async {
    final List<CartItem> items = customItems ?? ref.read(cartProvider);
    final selectedAddress = ref.read(selectedAddressProvider);
    final currentUser = ref.read(currentUserProvider);

    if (items.isEmpty) {
      return (error: 'Please select a service first', booking: null);
    }
    if (selectedAddress == null) {
      return (error: 'Please select a service address', booking: null);
    }

    state = const AsyncValue.loading();

    String? validPhone = contactPhone;
    if (validPhone == null || validPhone.isEmpty || validPhone.contains('@')) {
      final userPhone = currentUser?.phone;
      if (userPhone != null && userPhone.isNotEmpty && !userPhone.contains('@')) {
        validPhone = userPhone;
      } else {
        validPhone = '9876543210';
      }
    }

    final result = await _repo.createBooking(
      items: items,
      addressId: selectedAddress.id,
      scheduledDate: date,
      scheduledTimeSlot: slot.label,
      totalAmount: totalAmount,
      specialInstructions: specialInstructions,
      contactPhone: validPhone,
      customerName: currentUser?.name ?? 'Customer',
      // Fixed 2026-08-27: forward the selected address's coordinates so the
      // backend's ServiceRequest.latitude/longitude columns are actually
      // populated instead of staying null for every booking — see the note
      // in booking_repository.dart.
      latitude: selectedAddress.latitude,
      longitude: selectedAddress.longitude,
    );

    switch (result) {
      case Success(:final data):
        state = AsyncValue.data(data);
        // Clear grocery cart only if booking was created from grocery cart items
        if (customItems == null) {
          ref.read(cartProvider.notifier).clearCart();
        }
        // Invalidate bookings lists
        ref.invalidate(myBookingsProvider);
        return (error: null, booking: data);
      case Failure(:final error):
        state = AsyncValue.error(error, StackTrace.current);
        return (error: error.message, booking: null);
    }
  }

  // ── Cancel booking ────────────────────────────────────────────────────────
  Future<String?> cancelBooking(int id, String reason) async {
    final result = await _repo.cancelBooking(id: id, reason: reason);
    switch (result) {
      case Success(:final data):
        ref.invalidate(myBookingsProvider);
        ref.invalidate(bookingDetailProvider(id));
        state = AsyncValue.data(data);
        return null;
      case Failure(:final error):
        return error.message;
    }
  }

  // ── Reschedule booking ────────────────────────────────────────────────────
  Future<String?> rescheduleBooking({
    required int id,
    required String date,
    required String slot,
  }) async {
    final result = await _repo.rescheduleBooking(
      id: id,
      date: date,
      slot: slot,
    );
    switch (result) {
      case Success(:final data):
        ref.invalidate(myBookingsProvider);
        ref.invalidate(bookingDetailProvider(id));
        state = AsyncValue.data(data);
        return null;
      case Failure(:final error):
        return error.message;
    }
  }
}

final bookingActionControllerProvider =
    NotifierProvider<BookingActionController, AsyncValue<Booking?>>(
  BookingActionController.new,
);
