import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../booking/domain/booking_models.dart';
import '../../data/tracking_service.dart';

/// Screen 18: Live Tracking Screen
/// Matches reference screen 18 with GPS route visualizer, technician profile card,
/// direct call/message buttons, start OTP box, and service progress timeline.
class LiveTrackingScreen extends ConsumerStatefulWidget {
  const LiveTrackingScreen({
    super.key,
    required this.identifier,
    this.booking,
  });

  final String identifier;
  // Optional — present when reached from booking detail / my bookings.
  // Supplies the real assigned technician (name/phone/rating/photo) and
  // real service address, since the live-location feed itself only ever
  // carries position + ETA (see tracking_models.dart). Fixed 2026-08-27 —
  // previously this screen had no source for technician/address data other
  // than the feed, so it fell back to hardcoded placeholders whenever the
  // feed didn't include them.
  final Booking? booking;

  @override
  ConsumerState<LiveTrackingScreen> createState() => _LiveTrackingScreenState();
}

class _LiveTrackingScreenState extends ConsumerState<LiveTrackingScreen> {
  GoogleMapController? _mapController;
  final bool _mapError = false;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(trackingProvider(widget.identifier));
    final hasLiveData = tracking.hasLiveData;
    final techPos = LatLng(tracking.latitude, tracking.longitude);

    // Real service-address coordinates when known, from the booking passed
    // in via navigation — never a fabricated offset from the technician's
    // own position (fixed 2026-08-27; previously this was always
    // `techPos + 0.004`, a fake point with no relation to the actual
    // address).
    final bookingAddress = widget.booking?.address;
    final destPos = (bookingAddress?.latitude != null && bookingAddress?.longitude != null)
        ? LatLng(bookingAddress!.latitude!, bookingAddress.longitude!)
        : null;

    // Technician identity/contact/rating prefer the real Booking.technician
    // record (same data booking_detail_screen.dart shows) over the
    // live-location feed, which only ever carries position + ETA and a
    // best-effort name/phone. Fixed 2026-08-27 — previously this screen had
    // no access to Booking at all, so it showed the feed's fallbacks
    // ("Verified Professional") or a fully hardcoded "4.9 (420+ services)".
    final technician = widget.booking?.technician;
    final technicianName = technician?.name ?? tracking.technicianName;
    final technicianPhone = technician?.phone ?? tracking.technicianPhone;
    final technicianRating = technician?.rating;
    final technicianJobsCount = technician?.completedJobsCount;
    final technicianPhoto = technician?.profilePictureUrl;

    if (hasLiveData) {
      _mapController?.animateCamera(CameraUpdate.newLatLng(techPos));
    }

    // Fixed 2026-08-27: the "Service Status" progress list below was 5
    // entirely hardcoded _TimelineStep widgets — "Booking Confirmed" and
    // "Technician Assigned" always shown as completed, "On the Way" always
    // shown as the active step — regardless of the real booking status.
    // That's exactly the "no hardcoded/duplicate placeholders" bug reported
    // for this screen, just missed in the earlier pass over the map/card.
    // Derive the real stage from widget.booking.status (falling back to the
    // live tracking feed's own status string when no Booking was passed),
    // bucketed the same way as _TimelineTracker in booking_detail_screen.dart.
    final effectiveStatus = widget.booking?.status ?? tracking.status;
    final currentStep = switch (effectiveStatus) {
      'draft' ||
      'new_request' ||
      'pending_payment' ||
      'waiting_for_payment' ||
      'unassigned' ||
      'rescheduled' =>
        0,
      'confirmed' || 'reviewed' => 1,
      'assigned' || 'received' || 'accepted' => 1,
      'on_the_way' || 'arrived' || 'en_route' => 2,
      'in_progress' ||
      'awaiting_verification' ||
      'verified' ||
      'feedback_pending' ||
      'feedback_received' ||
      'rework_requested' ||
      'follow_up_required' =>
        3,
      'completed' || 'closed' => 4,
      _ => 0,
    };

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          'Live Tracking',
          style: TextStyle(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.navy),
          onPressed: () => context.pop(),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tracking.isLiveWs
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: tracking.isLiveWs
                    ? AppColors.primary
                    : const Color(0xFFF59E0B),
                width: 0.8,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: tracking.isLiveWs
                        ? AppColors.primary
                        : const Color(0xFFF59E0B),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  tracking.isLiveWs ? 'LIVE GPS' : 'SYNCING',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: tracking.isLiveWs
                        ? AppColors.primary
                        : const Color(0xFF92400E),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── 1. Map Visualizer Canvas ──
          Expanded(
            flex: 4,
            child: Stack(
              children: [
                if (!hasLiveData)
                  // Fixed 2026-08-27: previously a fake pin at a hardcoded
                  // Bangalore coordinate was drawn here (and labeled "LIVE
                  // GPS") even when no real technician position had ever
                  // arrived. Show an honest waiting state instead.
                  Container(
                    color: const Color(0xFFF1F5F9),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(strokeWidth: 2.5),
                          const SizedBox(height: 16),
                          Text(
                            tracking.statusMessage,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (!_mapError)
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: techPos,
                      zoom: 15.0,
                    ),
                    onMapCreated: (controller) {
                      _mapController = controller;
                    },
                    markers: {
                      Marker(
                        markerId: const MarkerId('technician'),
                        position: techPos,
                        icon: BitmapDescriptor.defaultMarkerWithHue(
                          BitmapDescriptor.hueOrange,
                        ),
                        infoWindow: InfoWindow(
                          title: technicianName ?? 'Technician',
                          snippet: '${tracking.etaMinutes} mins away',
                        ),
                      ),
                      if (destPos != null)
                        Marker(
                          markerId: const MarkerId('destination'),
                          position: destPos,
                          icon: BitmapDescriptor.defaultMarkerWithHue(
                            BitmapDescriptor.hueGreen,
                          ),
                          infoWindow: const InfoWindow(
                            title: 'Service Address',
                            snippet: 'Your scheduled service location',
                          ),
                        ),
                    },
                    polylines: {
                      if (destPos != null)
                        Polyline(
                          polylineId: const PolylineId('route'),
                          points: [techPos, destPos],
                          color: AppColors.primary,
                          width: 4,
                        ),
                    },
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                  )
                else
                  Container(
                    color: const Color(0xFFF1F5F9),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: CustomPaint(painter: _MapGridPainter()),
                        ),
                        Positioned.fill(
                          child: CustomPaint(painter: _RouteLinePainter()),
                        ),
                        const Positioned(
                          right: 48,
                          top: 60,
                          child: _MapPin(
                            label: 'Your Location',
                            icon: Icons.home_rounded,
                            color: AppColors.primary,
                          ),
                        ),
                        Positioned(
                          left: 60,
                          bottom: 80,
                          child: _MapPin(
                            label: tracking.technicianName ?? 'Technician',
                            icon: Icons.two_wheeler_rounded,
                            color: AppColors.navy,
                          ),
                        ),
                      ],
                    ),
                  ),

                // Floating ETA Banner
                Positioned(
                  top: 14,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.schedule_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Estimated Arrival',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                '${tracking.etaMinutes} mins away',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: AppColors.navy,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'ON TIME',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── 2. Technician Card & Timeline Bottom Sheet ──
          Expanded(
            flex: 6,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 16,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Start OTP Banner
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: const Color(0xFFFDE68A), width: 0.8),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.key_rounded,
                              size: 16, color: Color(0xFF92400E)),
                          SizedBox(width: 8),
                          Text(
                            'Share Start OTP with technician upon arrival',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Technician Card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: AppColors.border, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          ClipOval(
                            child: (technicianPhoto != null && technicianPhoto.isNotEmpty)
                                ? CachedNetworkImage(
                                    imageUrl: technicianPhoto,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => _TechAvatarFallback(
                                        name: technicianName),
                                    errorWidget: (context, url, error) =>
                                        _TechAvatarFallback(name: technicianName),
                                  )
                                : _TechAvatarFallback(name: technicianName),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  // Fixed 2026-08-27: no more "Verified
                                  // Professional" placeholder identity — if
                                  // neither the booking nor the live feed
                                  // has a name yet, say so plainly instead
                                  // of implying a specific person is known.
                                  technicianName ?? 'Technician not yet assigned',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
                                    color: AppColors.navy,
                                  ),
                                ),
                                // Only shown when the backend actually sent a
                                // rating — never the old hardcoded "4.9 (420+
                                // services)" shown for every technician.
                                if (technicianRating != null) ...[
                                  const SizedBox(height: 2),
                                  Row(
                                    children: [
                                      const Icon(Icons.star_rounded,
                                          size: 15, color: AppColors.star),
                                      const SizedBox(width: 3),
                                      Text(
                                        technicianJobsCount != null
                                            ? '${technicianRating.toStringAsFixed(1)} ($technicianJobsCount+ services)'
                                            : technicianRating.toStringAsFixed(1),
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          // Call Button — only shown with a real technician
                          // number. Fixed 2026-08-27: this previously fell
                          // back to a hardcoded support number ('1800123456')
                          // and dialed it silently as if it were the
                          // technician's own line.
                          if (technicianPhone != null && technicianPhone.isNotEmpty)
                            IconButton(
                              onPressed: () {
                                launchUrl(Uri.parse('tel:$technicianPhone'));
                              },
                              icon: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.call_rounded,
                                    color: Colors.white, size: 18),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Progress Timeline
                    const Text(
                      'Service Status',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.navy,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _TimelineStep(
                      title: 'Booking Confirmed',
                      subtitle: 'Your request has been placed',
                      isCompleted: currentStep > 0,
                      isActive: currentStep == 0,
                    ),
                    _TimelineStep(
                      title: 'Technician Assigned',
                      subtitle: 'Expert professional allocated',
                      isCompleted: currentStep > 1,
                      isActive: currentStep == 1,
                    ),
                    _TimelineStep(
                      title: 'On the Way',
                      subtitle: 'Technician is en route to your address',
                      isCompleted: currentStep > 2,
                      isActive: currentStep == 2,
                    ),
                    _TimelineStep(
                      title: 'Service in Progress',
                      subtitle: 'OTP verification & work begins',
                      isCompleted: currentStep > 3,
                      isActive: currentStep == 3,
                    ),
                    _TimelineStep(
                      title: 'Completed',
                      subtitle: 'Service finished & final invoice',
                      isCompleted: currentStep >= 4,
                      isActive: currentStep == 4,
                      isLast: true,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.isCompleted,
    required this.isActive,
    this.isLast = false,
  });

  final String title;
  final String subtitle;
  final bool isCompleted;
  final bool isActive;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.primary
                    : (isActive ? AppColors.navy : const Color(0xFFE2E8F0)),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: isCompleted
                    ? const Icon(Icons.check_rounded,
                        size: 14, color: Colors.white)
                    : (isActive
                        ? Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null),
              ),
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 32,
                color: isCompleted
                    ? AppColors.primary
                    : const Color(0xFFE2E8F0),
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: isCompleted || isActive
                      ? AppColors.navy
                      : AppColors.textSecondary,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
              if (!isLast) const SizedBox(height: 14),
            ],
          ),
        ),
      ],
    );
  }
}

class _TechAvatarFallback extends StatelessWidget {
  const _TechAvatarFallback({this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final initial = (name != null && name!.trim().isNotEmpty)
        ? name!.trim()[0].toUpperCase()
        : 'T';
    return Container(
      width: 48,
      height: 48,
      color: AppColors.navy,
      child: Center(
        child: Text(
          initial,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  const _MapPin({
    required this.label,
    required this.icon,
    required this.color,
  });

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 4,
              ),
            ],
          ),
          child: Text(
            label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.4),
                blurRadius: 8,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
      ],
    );
  }
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFD1D5DB)
      ..strokeWidth = 1.0;

    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _RouteLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(80, size.height - 100)
      ..cubicTo(
        size.width * 0.3,
        size.height * 0.5,
        size.width * 0.6,
        size.height * 0.4,
        size.width - 70,
        100,
      );

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

