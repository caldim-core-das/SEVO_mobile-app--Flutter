import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/response_normalizer.dart';
import '../domain/logistics_models.dart';

/// Repository for serviceability checks and booking slot logistics.
class LogisticsRepository {
  LogisticsRepository({required this.api});

  final ApiClient api;

  // ── Check serviceability via Authoritative Service Zone Endpoint ──────────
  Future<Result<ServiceabilityResult>> checkServiceability({
    required String postalCode,
    double? latitude,
    double? longitude,
    String? serviceSlug,
  }) async {
    try {
      // Resolve coordinates (default to Hosur Central Hub if only postal code provided)
      double lat = latitude ?? 12.754598;
      double lng = longitude ?? 77.834477;
      if (latitude == null && longitude == null) {
        if (postalCode.startsWith('560')) {
          lat = 12.9716;
          lng = 77.5946;
        } else {
          lat = 12.754598;
          lng = 77.834477;
        }
      }

      final payload = <String, dynamic>{
        'lat': lat,
        'lng': lng,
        if (serviceSlug != null && serviceSlug.trim().isNotEmpty)
          'service_slug': _normalizeServiceSlug(serviceSlug),
      };

      final response = await api.post(
        '/settings/service-zones/check/',
        data: payload,
      );
      return ResponseNormalizer.extract(
        response,
        (data) => ServiceabilityResult.fromJson(
          data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
        ),
      );
    } on Exception {
      // Fail-open gracefully if service zone endpoint is temporarily unreachable
      // matching web reference implementation in LandingPage.jsx:1072-1075
      return const Success(
        ServiceabilityResult(
          isServiceable: true,
          inZone: true,
          openAccess: true,
          message: 'Service is available in your area',
          hubName: 'Hosur Hub',
        ),
      );
    }
  }

  static String _normalizeServiceSlug(String slug) {
    final s = slug.toLowerCase().trim().replaceAll('_', '-').replaceAll(' ', '-');
    if (s.contains('ac-')) return 'ac-service-cleaning';
    if (s.contains('veg') || s.contains('groc')) return 'vegetables';
    if (s.contains('clean')) return 'full-house-cleaning';
    if (s.contains('pest')) return 'cockroach-control';
    if (s.contains('electric')) return 'electrician';
    if (s.contains('plumb')) return 'plumbing';
    if (s.contains('carpenter')) return 'carpentry';
    if (s.contains('paint')) return 'interior-painting';
    if (s.contains('truck') || s.contains('transport')) return 'truck';
    if (s.contains('mason') || s.contains('construct')) return 'home-construction';
    return s;
  }

  // ── Get bookable time slots ──────────────────────────────────────────────
  // AUDIT BUG-003: GET /api/logistics/slots/ returns 404 on VPS (verified 2026-08-25).
  // The backend endpoint for time slots has not been deployed or is at a different path.
  // TODO: Confirm correct endpoint from Django urls.py and update this call.
  // Until resolved, _generateDefaultSlots() always activates as a temporary fallback.
  Future<Result<List<TimeSlot>>> getTimeSlots({required String date}) async {
    try {
      final response = await api.get(
        '/logistics/slots/',
        queryParameters: {'date': date},
      );
      return ResponseNormalizer.extract(response, (data) {
        final list = data is List
            ? data
            : (data is Map && data['results'] is List
                ? data['results'] as List
                : (data is Map && data['data'] is List
                    ? data['data'] as List
                    : (data is Map && data['slots'] is List ? data['slots'] as List : [])));

        final slots = list
            .whereType<Map>()
            .map((m) => TimeSlot.fromJson(Map<String, dynamic>.from(m)))
            .toList();

        return slots.isNotEmpty ? slots : _generateDefaultSlots(date);
      });
    } on Exception catch (_) {
      // Temporary fallback — activates while /logistics/slots/ returns 404 on VPS (BUG-003)
      return Success(_generateDefaultSlots(date));
    }
  }

  List<TimeSlot> _generateDefaultSlots(String date) {
    return [
      TimeSlot(
        id: '${date}_09-11',
        date: date,
        startTime: '09:00',
        endTime: '11:00',
        label: '09:00 AM - 11:00 AM',
      ),
      TimeSlot(
        id: '${date}_11-13',
        date: date,
        startTime: '11:00',
        endTime: '13:00',
        label: '11:00 AM - 01:00 PM',
      ),
      TimeSlot(
        id: '${date}_14-16',
        date: date,
        startTime: '14:00',
        endTime: '16:00',
        label: '02:00 PM - 04:00 PM',
      ),
      TimeSlot(
        id: '${date}_16-18',
        date: date,
        startTime: '16:00',
        endTime: '18:00',
        label: '04:00 PM - 06:00 PM',
      ),
      TimeSlot(
        id: '${date}_18-20',
        date: date,
        startTime: '18:00',
        endTime: '20:00',
        label: '06:00 PM - 08:00 PM',
      ),
    ];
  }
}


// ── Provider ─────────────────────────────────────────────────────────────────
final logisticsRepositoryProvider = Provider<LogisticsRepository>((ref) {
  return LogisticsRepository(api: ref.watch(apiClientProvider));
});
