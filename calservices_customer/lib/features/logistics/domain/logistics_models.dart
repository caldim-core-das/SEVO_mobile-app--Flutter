import 'package:equatable/equatable.dart';

import '../../../core/network/response_normalizer.dart';

/// Result of checking whether a location/pincode is serviceable.
class ServiceabilityResult extends Equatable {
  const ServiceabilityResult({
    required this.isServiceable,
    required this.message,
    this.hubName,
    this.estimatedArrivalMinutes,
    this.inZone = true,
    this.openAccess = false,
    this.availableServices = const [],
    this.serviceAllowed,
  });

  final bool isServiceable;
  final String message;
  final String? hubName;
  final int? estimatedArrivalMinutes;
  final bool inZone;
  final bool openAccess;
  final List<String> availableServices;
  final bool? serviceAllowed;

  factory ServiceabilityResult.fromJson(Map<String, dynamic> json) {
    final inZone = parseBoolOrDefault(json['in_zone'] ?? json['is_serviceable'] ?? json['serviceable'], true);
    final openAccess = parseBoolOrDefault(json['open_access'], false);
    final serviceAllowed = json['service_allowed'] is bool ? json['service_allowed'] as bool : null;

    final zone = json['zone'] is Map ? json['zone'] as Map : null;
    final hubName = zone != null ? zone['name']?.toString() : (json['hub_name']?.toString() ?? json['hub']?.toString());

    final rawServices = json['available_services'];
    final availableServices = rawServices is List
        ? rawServices.map((e) => e.toString()).toList()
        : const <String>[];

    final isServiceable = inZone && (serviceAllowed ?? true);

    return ServiceabilityResult(
      isServiceable: isServiceable,
      inZone: inZone,
      openAccess: openAccess,
      serviceAllowed: serviceAllowed,
      availableServices: availableServices,
      message: json['message']?.toString() ??
          (isServiceable
              ? 'Great! Service is available at this location.'
              : 'Sorry, this area is currently outside our service zone.'),
      hubName: hubName ?? (isServiceable ? 'Hosur Hub' : null),
      estimatedArrivalMinutes:
          parseIntOrNull(json['estimated_arrival_minutes'] ?? json['eta']),
    );
  }

  factory ServiceabilityResult.available([String? hub]) => ServiceabilityResult(
        isServiceable: true,
        inZone: true,
        message: 'Service is available at your location',
        hubName: hub ?? 'Hosur Hub',
      );

  factory ServiceabilityResult.unavailable([String? reason]) =>
      ServiceabilityResult(
        isServiceable: false,
        inZone: false,
        message: reason ?? 'Service not available in this area currently.',
      );

  @override
  List<Object?> get props => [
        isServiceable,
        message,
        hubName,
        estimatedArrivalMinutes,
        inZone,
        openAccess,
        availableServices,
        serviceAllowed,
      ];
}


/// A bookable appointment time window.
class TimeSlot extends Equatable {
  const TimeSlot({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.label,
    this.isAvailable = true,
  });

  final String id;
  final String date; // YYYY-MM-DD
  final String startTime; // e.g. "09:00"
  final String endTime; // e.g. "11:00"
  final String label; // e.g. "09:00 AM - 11:00 AM"
  final bool isAvailable;

  factory TimeSlot.fromJson(Map<String, dynamic> json) {
    final start = json['start_time']?.toString() ?? '09:00';
    final end = json['end_time']?.toString() ?? '11:00';
    return TimeSlot(
      id: (json['id'] ?? '$start-$end').toString(),
      date: json['date']?.toString() ?? '',
      startTime: start,
      endTime: end,
      label: json['label']?.toString() ?? '$start - $end',
      isAvailable: parseBoolOrDefault(json['is_available'] ?? json['available'], true),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'start_time': startTime,
        'end_time': endTime,
        'label': label,
        'is_available': isAvailable,
      };

  @override
  List<Object?> get props => [id, date, startTime, endTime, label, isAvailable];
}
