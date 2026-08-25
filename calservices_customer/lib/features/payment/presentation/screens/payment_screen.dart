import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../booking/domain/booking_providers.dart';
import '../../domain/payment_controller.dart';
import '../../domain/payment_models.dart';

/// Screen for processing Razorpay payments (Advance deposit or Balance settlement).
class PaymentScreen extends ConsumerWidget {
  const PaymentScreen({
    super.key,
    required this.bookingId,
    this.paymentType = 'advance',
  });

  final int bookingId;
  final String paymentType; // 'advance' | 'balance' | 'full'

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final bookingAsync = ref.watch(bookingDetailProvider(bookingId));
    final paymentState = ref.watch(paymentControllerProvider);

    // Listen for payment success / failure
    ref.listen(paymentControllerProvider, (previous, next) {
      if (next is PaymentSuccess) {
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: AppColors.success),
                SizedBox(width: 8),
                Text('Payment Successful!'),
              ],
            ),
            content: Text(
              'Your payment of ₹${next.paymentId.isNotEmpty ? "" : ""} has been received successfully.\n\nTransaction ID: ${next.paymentId}',
              style: const TextStyle(fontSize: 13),
            ),
            actions: [
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.go('/bookings/$bookingId');
                },
                child: const Text('View Booking'),
              ),
            ],
          ),
        );
      } else if (next is PaymentFailed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.errorMessage),
            backgroundColor: AppColors.error,
            action: SnackBarAction(
              label: 'Retry',
              textColor: Colors.white,
              onPressed: () {
                final booking = bookingAsync.valueOrNull;
                if (booking != null) {
                  final amount = paymentType == 'advance'
                      ? booking.advanceAmount
                      : booking.balanceAmount;
                  ref.read(paymentControllerProvider.notifier).startPayment(
                        booking: booking,
                        amount: amount,
                        paymentType: paymentType,
                      );
                }
              },
            ),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          paymentType == 'advance' ? 'Pay Booking Advance' : 'Pay Remaining Balance',
        ),
      ),
      body: bookingAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            children: [
              ShimmerCard(height: 140),
              SizedBox(height: 16),
              ShimmerCard(height: 180),
            ],
          ),
        ),
        error: (err, stackTrace) => ErrorStateWidget(
          message: err.toString(),
          onRetry: () => ref.refresh(bookingDetailProvider(bookingId)),
        ),
        data: (booking) {
          final amount = paymentType == 'advance'
              ? booking.advanceAmount
              : (paymentType == 'balance' ? booking.balanceAmount : booking.totalAmount);

          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Amount Card ─────────────────────────────────────────
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border, width: 0.5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Text(
                              paymentType == 'advance'
                                  ? 'Advance Deposit Payable'
                                  : 'Remaining Balance Payable',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '₹$amount',
                              style: theme.textTheme.displayMedium?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceVariant,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Booking Ref: ${booking.requestId}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ── Booking Summary Breakdown ───────────────────────────
                    Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border, width: 0.5),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Payment Breakdown',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _SummaryRow(
                              label: 'Total Service Value',
                              value: '₹${booking.totalAmount}',
                            ),
                            const SizedBox(height: 8),
                            _SummaryRow(
                              label: 'Advance Deposit',
                              value: '₹${booking.advanceAmount}',
                            ),
                            const SizedBox(height: 8),
                            _SummaryRow(
                              label: 'Balance after service',
                              value: '₹${booking.balanceAmount}',
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ── Supported Gateways / Security Guarantee ─────────────
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border, width: 0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.lock_outline,
                                color: AppColors.primary,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text(
                                '100% Secure Payment via Razorpay',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              'UPI (GPay, PhonePe, Paytm)',
                              'Credit & Debit Cards',
                              'NetBanking (50+ Banks)',
                              'Wallets',
                            ].map((method) {
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  method,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── Pay Now CTA ─────────────────────────────────────────
                    FilledButton.icon(
                      onPressed: paymentState is PaymentProcessing
                          ? null
                          : () {
                              ref
                                  .read(paymentControllerProvider.notifier)
                                  .startPayment(
                                    booking: booking,
                                    amount: amount,
                                    paymentType: paymentType,
                                  );
                            },
                      icon: const Icon(Icons.payment),
                      label: Text('Pay ₹$amount via Razorpay'),
                    ),

                    const SizedBox(height: 16),
                    Center(
                      child: TextButton(
                        onPressed: () => context.pop(),
                        child: const Text('Pay Later / Cancel'),
                      ),
                    ),
                  ],
                ),
              ),

              // Processing overlay
              if (paymentState is PaymentProcessing) ...[
                Container(
                  color: Colors.black.withValues(alpha: 0.5),
                  child: Center(
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              paymentState.statusMessage,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
