import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../domain/logistics_providers.dart';

/// Reusable widget for booking date and time slot selection.
class SlotPickerWidget extends ConsumerWidget {
  const SlotPickerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final selectedDate = ref.watch(selectedBookingDateProvider);
    final selectedSlot = ref.watch(selectedTimeSlotProvider);
    final slotsAsync = ref.watch(currentSelectedDateSlotsProvider);

    final next7Days = List.generate(7, (i) => DateTime.now().add(Duration(days: i)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 1. Date Selector Strip ──────────────────────────────────────────
        Text(
          'Select Service Date',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 94,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: next7Days.length,
            separatorBuilder: (context, index) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final date = next7Days[index];
              final isSelected = DateUtils.isSameDay(date, selectedDate);
              final isToday = DateUtils.isSameDay(date, DateTime.now());

              return Material(
                color: isSelected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                elevation: isSelected ? 2 : 0.5,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    ref.read(selectedBookingDateProvider.notifier).state = date;
                    // Reset slot when date changes
                    ref.read(selectedTimeSlotProvider.notifier).state = null;
                  },
                  child: Container(
                    width: 68,
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.border,
                        width: isSelected ? 1.5 : 0.5,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isToday ? 'TODAY' : DateFormat('EEE').format(date).toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white70 : AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('d').format(date),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          DateFormat('MMM').format(date),
                          style: TextStyle(
                            fontSize: 10,
                            color: isSelected ? Colors.white70 : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 24),

        // ── 2. Time Slot Grid ───────────────────────────────────────────────
        Text(
          'Select Time Slot',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        slotsAsync.when(
          loading: () => const ShimmerCard(height: 120),
          error: (err, stackTrace) => ErrorStateWidget(
            message: 'Unable to load slots. Tap to retry.',
            onRetry: () => ref.refresh(currentSelectedDateSlotsProvider),
          ),
          data: (slots) {
            if (slots.isEmpty) {
              return const EmptyStateWidget(
                title: 'No Available Slots',
                subtitle: 'All slots for this date are booked. Please select another date.',
                emoji: '📅',
              );
            }

            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: slots.map((slot) {
                final isSelected = selectedSlot?.id == slot.id;

                return Material(
                  color: isSelected
                      ? AppColors.surfaceVariant
                      : (slot.isAvailable ? AppColors.surface : AppColors.background),
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: slot.isAvailable
                        ? () {
                            ref.read(selectedTimeSlotProvider.notifier).state = slot;
                          }
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primary
                              : (slot.isAvailable ? AppColors.border : AppColors.divider),
                          width: isSelected ? 2 : 0.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule,
                            size: 16,
                            color: isSelected
                                ? AppColors.primary
                                : (slot.isAvailable
                                    ? AppColors.textSecondary
                                    : AppColors.textHint),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            slot.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                              color: isSelected
                                  ? AppColors.primary
                                  : (slot.isAvailable
                                      ? AppColors.textPrimary
                                      : AppColors.textHint),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
