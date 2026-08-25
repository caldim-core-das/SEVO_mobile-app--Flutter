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

  factory TrackingUpdate.fromJson(Map<String, dynamic> json, {bool isWs = true}) {
    final lat = parseDouble(json['latitude'] ?? json['lat'], fallback: 12.9716);
    final lng = parseDouble(json['longitude'] ?? json['lng'], fallback: 77.5946);

    return TrackingUpdate(
      latitude: lat,
      longitude: lng,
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
    );
  }

  factory TrackingUpdate.initial([String? name]) => TrackingUpdate(
        latitude: 12.9716,
        longitude: 77.5946,
        status: 'en_route',
        statusMessage: 'Technician is en route to your service address.',
        etaMinutes: 15,
        technicianName: name ?? 'Assigned Professional',
        updatedAt: DateTime.now(),
        isLiveWs: true,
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
      ];
}
