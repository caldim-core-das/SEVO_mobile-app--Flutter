import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/api_error.dart';
import '../data/logistics_repository.dart';
import 'logistics_models.dart';

/// Currently selected booking appointment date.
final selectedBookingDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  // If after 5 PM, default to tomorrow
  return now.hour >= 17 ? now.add(const Duration(days: 1)) : now;
});

/// Currently selected booking time slot.
final selectedTimeSlotProvider = StateProvider<TimeSlot?>((ref) => null);

/// Provider fetching time slots for a given date formatted as YYYY-MM-DD.
final timeSlotsProvider =
    FutureProvider.family<List<TimeSlot>, String>((ref, date) async {
  final repo = ref.watch(logisticsRepositoryProvider);
  final result = await repo.getTimeSlots(date: date);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});

/// Convenience provider for slots of the currently selected date.
final currentSelectedDateSlotsProvider = FutureProvider<List<TimeSlot>>((ref) {
  final selectedDate = ref.watch(selectedBookingDateProvider);
  final dateString = DateFormat('yyyy-MM-dd').format(selectedDate);
  return ref.watch(timeSlotsProvider(dateString).future);
});

/// Provider checking serviceability for a pincode.
final serviceabilityProvider =
    FutureProvider.family<ServiceabilityResult, String>((ref, pincode) async {
  if (pincode.trim().length != 6) {
    return const ServiceabilityResult(
      isServiceable: false,
      message: 'Please enter a valid 6-digit postal code',
    );
  }

  final repo = ref.watch(logisticsRepositoryProvider);
  final result = await repo.checkServiceability(postalCode: pincode);

  return switch (result) {
    Success(:final data) => data,
    Failure(:final error) => throw error,
  };
});
