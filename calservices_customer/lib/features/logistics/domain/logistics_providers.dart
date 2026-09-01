import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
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

/// Customer location state model.
class CustomerLocationState {
  const CustomerLocationState({
    this.address = 'Hosur, Tamil Nadu',
    this.pincode = '635109',
    this.latitude = 12.7409,
    this.longitude = 77.8253,
    this.isDetected = true,
  });

  final String address;
  final String pincode;
  final double latitude;
  final double longitude;
  final bool isDetected;

  CustomerLocationState copyWith({
    String? address,
    String? pincode,
    double? latitude,
    double? longitude,
    bool? isDetected,
  }) {
    return CustomerLocationState(
      address: address ?? this.address,
      pincode: pincode ?? this.pincode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDetected: isDetected ?? this.isDetected,
    );
  }
}

/// Customer location notifier provider.
class CustomerLocationNotifier extends StateNotifier<CustomerLocationState> {
  CustomerLocationNotifier() : super(const CustomerLocationState());

  // Fixed 2026-08-27: this previously never touched the device's actual GPS
  // at all — it just always set the same hardcoded "Current Location,
  // Hosur" / 635109, regardless of where the customer actually was. Now it
  // reads the real device position (respecting permission state) and
  // reverse-geocodes it, falling back to the previous state (never to fake
  // coordinates) if location is unavailable/denied.
  Future<void> detectAndSetCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );

      String address = state.address;
      String pincode = state.pincode;
      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final locality = (p.locality ?? '').trim();
          final adminArea = (p.administrativeArea ?? '').trim();
          if (locality.isNotEmpty || adminArea.isNotEmpty) {
            address = [locality, adminArea].where((s) => s.isNotEmpty).join(', ');
          }
          if ((p.postalCode ?? '').trim().isNotEmpty) {
            pincode = p.postalCode!.trim();
          }
        }
      } catch (_) {
        // Reverse geocoding is best-effort — coordinates below are still real.
      }

      state = state.copyWith(
        address: address,
        pincode: pincode,
        latitude: position.latitude,
        longitude: position.longitude,
        isDetected: true,
      );
    } catch (_) {
      // Leave state unchanged on any GPS failure rather than substituting
      // fake coordinates.
    }
  }

  void setManualLocation(String address, String pincode) {
    state = state.copyWith(
      address: address,
      pincode: pincode,
      isDetected: false,
    );
  }
}

final customerLocationProvider =
    StateNotifierProvider<CustomerLocationNotifier, CustomerLocationState>(
        (ref) => CustomerLocationNotifier());

