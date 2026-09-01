import 'package:equatable/equatable.dart';

import '../../../core/network/response_normalizer.dart';

/// Tracking event / position update from WebSocket or REST polling fallback.
class TrackingUpdate extends Equatable {
  const TrackingUpdate({
    required this.latitude,
    required this.longitude,
    this.heading,
    this.speed,
    required this.status,
    required this.statusMessage,
    required this.etaMinutes,
    this.technicianName,
    this.technicianPhone,
    required this.updatedAt,
    this.isLiveWs = true,
    this.hasLiveData = true,
  });

  final double latitude;
  final double longitude;
  final double? heading;
  final double? speed;
  final String status;
  final String statusMessage;
  final int etaMinutes;
  final String? technicianName;
  final String? technicianPhone;
  final DateTime updatedAt;
  final bool isLiveWs;
  // Fixed 2026-08-27: distinguishes "we actually received a real position
  // from the backend" from the placeholder state before any WS/REST
  // response has arrived. Previously .initial() looked identical to a real
  // update (same shape, isLiveWs: true) so the screen showed a "LIVE GPS"
  // badge and a pin over a hardcoded Bangalore coordinate even when no real
  // signal had ever arrived. false only for the never-received-data case.
  final bool hasLiveData;

  factory TrackingUpdate.fromJson(Map<String, dynamic> json, {bool isWs = true}) {
    final lat = parseDoubleOrNull(json['latitude'] ?? json['lat']);
    final lng = parseDoubleOrNull(json['longitude'] ?? json['lng']);

    return TrackingUpdate(
      latitude: lat ?? 0,
      longitude: lng ?? 0,
      heading: parseDoubleOrNull(json['heading']),
      speed: parseDoubleOrNull(json['speed']),
      status: (json['status'] ?? 'en_route').toString(),
      statusMessage: (json['status_message'] ?? json['message'] ?? 'Technician is on the way to your location.').toString(),
      etaMinutes: parseInt(json['eta_minutes'] ?? json['eta'], fallback: 15),
      technicianName: json['technician_name']?.toString() ?? json['technician']?.toString(),
      technicianPhone: json['technician_phone']?.toString() ?? json['phone']?.toString(),
      updatedAt: json['timestamp'] != null
          ? DateTime.tryParse(json['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
      isLiveWs: isWs,
      // A response that carries no coordinates at all isn't a real position
      // fix — treat it the same as "no live data yet" rather than plotting
      // a fake (0, 0) pin.
      hasLiveData: lat != null && lng != null,
    );
  }

  factory TrackingUpdate.initial([String? name]) => TrackingUpdate(
        latitude: 0,
        longitude: 0,
        status: 'en_route',
        statusMessage: 'Waiting for the technician\'s live location...',
        etaMinutes: 0,
        technicianName: name,
        updatedAt: DateTime.now(),
        isLiveWs: false,
        hasLiveData: false,
      );

  @override
  List<Object?> get props => [
        latitude,
        longitude,
        heading,
        speed,
        status,
        statusMessage,
        etaMinutes,
        technicianName,
        technicianPhone,
        updatedAt,
        isLiveWs,
        hasLiveData,
      ];
}
