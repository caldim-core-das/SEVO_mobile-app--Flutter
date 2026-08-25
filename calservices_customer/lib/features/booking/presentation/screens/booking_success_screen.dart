import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../domain/booking_models.dart';
import '../../domain/booking_providers.dart';

/// Screen confirming successful booking placement.
class BookingSuccessScreen extends ConsumerWidget {
  const BookingSuccessScreen({
    super.key,
    required this.bookingId,
    this.initialBooking,
  });

  final int bookingId;
  final Booking? initialBooking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bookingAsync = ref.watch(bookingDetailProvider(bookingId));

    final booking = initialBooking ?? bookingAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Booking Confirmed'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 20),

              // Animated Success Check Icon
              Container(
                width: 90,
                height: 90,
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.check_circle_rounded,
                    color: AppColors.success,
                    size: 58,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'Booking Placed Successfully!',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your service request has been received. Our verified technician will arrive during your chosen time slot.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              // Booking summary card
              if (booking != null) ...[
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: AppColors.border, width: 0.5),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _SummaryRow(
                          label: 'Request ID',
                          value: booking.requestId,
                          isHighlight: true,
                        ),
                        const Divider(height: 20),
                        _SummaryRow(
                          label: 'Service Date',
                          value: booking.scheduledDate,
                        ),
                        const SizedBox(height: 10),
                        _SummaryRow(
                          label: 'Time Slot',
                          value: booking.scheduledTimeSlot,
                        ),
                        const SizedBox(height: 10),
                        _SummaryRow(
                          label: 'Total Amount',
                          value: '₹${booking.totalAmount}',
                        ),
                        if (booking.address != null) ...[
                          const Divider(height: 20),
                          _SummaryRow(
                            label: 'Service Location',
                            value: booking.address!.formattedAddress,
                            isMultiLine: true,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
              ],

              // CTA buttons
              FilledButton(
                onPressed: () => context.go('/bookings/$bookingId', extra: booking),
                child: const Text('View Booking Details'),
              ),
              const SizedBox(height: 12),

              OutlinedButton(
                onPressed: () => context.go('/'),
                child: const Text('Back to Home'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isHighlight = false,
    this.isMultiLine = false,
  });

  final String label;
  final String value;
  final bool isHighlight;
  final bool isMultiLine;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment:
          isMultiLine ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: isHighlight ? 15 : 13,
              fontWeight: isHighlight ? FontWeight.bold : FontWeight.w600,
              color: isHighlight ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
