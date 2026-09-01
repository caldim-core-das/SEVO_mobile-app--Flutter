import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Shimmer loading placeholder for any list or card.
class ShimmerCard extends StatefulWidget {
  const ShimmerCard({
    super.key,
    this.height = 120,
    this.width = double.infinity,
    this.borderRadius = 12,
  });

  final double height;
  final double width;
  final double borderRadius;

  @override
  State<ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<ShimmerCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value + 1, 0),
              colors: const [
                AppColors.shimmerBase,
                AppColors.shimmerHighlight,
                AppColors.shimmerBase,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Empty state widget shown when a list has no items.
class EmptyStateWidget extends StatelessWidget {
  const EmptyStateWidget({
    super.key,
    required this.title,
    required this.subtitle,
    this.emoji = '📭',
    this.action,
    this.actionLabel,
  });

  final String title;
  final String subtitle;
  final String emoji;
  final VoidCallback? action;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 20),
            Text(
              title,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (action != null && actionLabel != null) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: action,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Error state widget shown when a network call fails.
class ErrorStateWidget extends StatelessWidget {
  const ErrorStateWidget({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              size: 64,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 20),
            Text(
              'Something went wrong',
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Status chip for booking status display.
class BookingStatusChip extends StatelessWidget {
  const BookingStatusChip({super.key, required this.status});

  final String status;

  // Fixed 2026-08-27: only 7 of the real 23 ServiceRequest statuses had a
  // friendly label/color — every other real status (unassigned, arrived,
  // on_the_way, accepted, received, reviewed, rejected, etc.) fell back to
  // displaying the raw snake_case string in a neutral gray chip. That
  // fallback was honest (never a fabricated label) but not polished, so
  // it's extended here to cover the full documented lifecycle
  // (backend/service_requests/state_machine.py), bucketed by similarity to
  // the closest status that already had styling.
  static const _statusConfig = <String, (Color, Color, String)>{
    'draft': (Color(0xFFDDEDFF), AppColors.statusNewRequest, 'Draft'),
    'new_request': (Color(0xFFDDEDFF), AppColors.statusNewRequest, 'New'),
    'pending_payment': (Color(0xFFDDEDFF), AppColors.statusNewRequest, 'Pending Payment'),
    'waiting_for_payment': (Color(0xFFDDEDFF), AppColors.statusNewRequest, 'Awaiting Payment'),
    'unassigned': (Color(0xFFDDEDFF), AppColors.statusNewRequest, 'Unassigned'),
    'rescheduled': (Color(0xFFDDEDFF), AppColors.statusNewRequest, 'Rescheduled'),
    'confirmed': (Color(0xFFE6F5EE), AppColors.statusConfirmed, 'Confirmed'),
    'reviewed': (Color(0xFFE6F5EE), AppColors.statusConfirmed, 'Reviewed'),
    'assigned': (Color(0xFFF3E8FF), AppColors.statusAssigned, 'Assigned'),
    'received': (Color(0xFFF3E8FF), AppColors.statusAssigned, 'Received'),
    'accepted': (Color(0xFFF3E8FF), AppColors.statusAssigned, 'Accepted'),
    'on_the_way': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'On the Way'),
    'arrived': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Arrived'),
    'in_progress': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'In Progress'),
    'awaiting_verification': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Awaiting Verification'),
    'verified': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Verified'),
    'feedback_pending': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Feedback Pending'),
    'feedback_received': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Feedback Received'),
    'rework_requested': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Rework Requested'),
    'follow_up_required': (Color(0xFFFFF7E6), AppColors.statusInProgress, 'Follow-up Required'),
    'completed': (Color(0xFFD1FAE5), AppColors.statusCompleted, 'Completed'),
    'closed': (Color(0xFFD1FAE5), AppColors.statusCompleted, 'Closed'),
    'cancelled': (Color(0xFFFEE2E2), AppColors.statusCancelled, 'Cancelled'),
    'rejected': (Color(0xFFFEE2E2), AppColors.statusCancelled, 'Rejected'),
    'refund_requested': (Color(0xFFFEF3C7), AppColors.statusRefundRequested, 'Refund Requested'),
  };

  @override
  Widget build(BuildContext context) {
    final config = _statusConfig[status] ??
        (AppColors.shimmerBase, AppColors.textSecondary, status);
    final (bgColor, textColor, label) = config;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
