import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../../shared/widgets/common_widgets.dart';
import '../../../addresses/domain/address_notifier.dart';
import '../../../auth/domain/auth_notifier.dart';
import '../../../catalog/domain/catalog_models.dart';
import '../../../catalog/domain/catalog_providers.dart';
import '../../../logistics/domain/logistics_providers.dart';
import '../../../logistics/presentation/widgets/slot_picker_widget.dart';
import '../../domain/booking_models.dart';
import '../../domain/booking_providers.dart';
import '../../domain/cart_notifier.dart';

/// Screen for scheduling, address confirmation, and final order placement.
class CheckoutScreen extends ConsumerStatefulWidget {
  const CheckoutScreen({
    super.key,
    this.initialServiceSlug,
    this.initialService,
  });

  final String? initialServiceSlug;
  final ServiceItem? initialService;

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _notesController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isLoading = false;
  ServiceItem? _scheduledService;
  int _serviceQuantity = 1;

  @override
  void initState() {
    super.initState();
    _scheduledService = widget.initialService;
    _bootstrapInitialService();
  }

  void _bootstrapInitialService() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_scheduledService == null && widget.initialServiceSlug != null) {
        final fetched = await ref.read(
          serviceDetailProvider(widget.initialServiceSlug!).future,
        );
        if (mounted) {
          setState(() {
            _scheduledService = fetched;
          });
        }
      }

      final target = _scheduledService;
      if (target != null && target.flowType == CatalogFlowType.grocery) {
        debugPrint(
            '[CheckoutScreen] Item is a grocery item: ID ${target.id} ("${target.title}"). Redirecting to /cart...');
        ref.read(cartProvider.notifier).addService(target);
        if (mounted) {
          context.go('/cart');
        }
        return;
      }
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handlePlaceOrder() async {
    final selectedAddress = ref.read(selectedAddressProvider);
    final selectedDate = ref.read(selectedBookingDateProvider);
    final selectedSlot = ref.read(selectedTimeSlotProvider);
    final currentUser = ref.read(currentUserProvider);

    final List<CartItem> itemsToBook;
    if (_scheduledService != null) {
      itemsToBook = [
        CartItem(
          service: _scheduledService!,
          quantity: _serviceQuantity,
          customNotes: _notesController.text.trim().isEmpty ? null : _notesController.text.trim(),
        ),
      ];
    } else {
      itemsToBook = ref.read(cartProvider);
    }

    if (itemsToBook.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a service first.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    if (selectedAddress == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select or add a service address.'),
          backgroundColor: AppColors.warning,
        ),
      );
      context.push('/addresses?select=true');
      return;
    }

    if (selectedSlot == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an appointment time slot.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    for (final item in itemsToBook) {
      debugPrint(
          '[CheckoutScreen] Confirming booking for service: ID ${item.service.id}, title: "${item.service.title}", slug: "${item.service.slug}", qty: ${item.quantity}');
    }

    final dateFormatted = DateFormat('yyyy-MM-dd').format(selectedDate);
    final contactPhone = _phoneController.text.trim().isNotEmpty
        ? _phoneController.text.trim()
        : currentUser?.phone;

    final result = await ref
        .read(bookingActionControllerProvider.notifier)
        .createBooking(
          customItems: _scheduledService != null ? itemsToBook : null,
          date: dateFormatted,
          slot: selectedSlot,
          specialInstructions: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          contactPhone: contactPhone,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error!), backgroundColor: AppColors.error),
      );
    } else if (result.booking != null) {
      // Proceed to booking success screen
      context.go('/bookings/success/${result.booking!.id}', extra: result.booking);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cartItems = ref.watch(cartProvider);
    final fallbackSummary = ref.watch(cartSummaryProvider);
    final selectedAddress = ref.watch(selectedAddressProvider);

    final bool hasScheduledService = _scheduledService != null;
    final bool hasItems = hasScheduledService || cartItems.isNotEmpty;

    final Decimal subtotal;
    final int totalItemCount;
    if (hasScheduledService) {
      subtotal = _scheduledService!.effectivePrice * Decimal.fromInt(_serviceQuantity);
      totalItemCount = _serviceQuantity;
    } else {
      subtotal = fallbackSummary.subtotal;
      totalItemCount = fallbackSummary.itemCount;
    }

    final Decimal serviceFee = Decimal.fromInt(29);
    final Decimal taxes = ((subtotal * Decimal.fromInt(5)) / Decimal.fromInt(100)).toDecimal();
    final Decimal grandTotal = subtotal + serviceFee + taxes;

    final Decimal twentyPercent = ((grandTotal * Decimal.fromInt(20)) / Decimal.fromInt(100)).toDecimal();
    final Decimal minFloor = Decimal.fromInt(149);
    final Decimal advancePayable = grandTotal <= minFloor ? grandTotal : (twentyPercent < minFloor ? minFloor : twentyPercent);
    final Decimal balancePayable = grandTotal > advancePayable ? grandTotal - advancePayable : Decimal.zero;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Checkout & Schedule'),
      ),
      body: !hasItems
          ? EmptyStateWidget(
              title: 'No Service Selected',
              subtitle: 'Select services from our catalog to get started.',
              emoji: '🛠️',
              actionLabel: 'Browse Services',
              action: () => context.go('/'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── 1. Selected Services Card ─────────────────────────────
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Selected Services ($totalItemCount)',
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => context.push('/search'),
                                icon: const Icon(Icons.add, size: 16),
                                label: const Text('Add More'),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          if (hasScheduledService)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _scheduledService!.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '₹${_scheduledService!.effectivePrice} each',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  // Quantity modifier
                                  Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceVariant,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        IconButton(
                                          icon: const Icon(Icons.remove, size: 16),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                          onPressed: _serviceQuantity > 1
                                              ? () => setState(() => _serviceQuantity--)
                                              : null,
                                        ),
                                        Text(
                                          '$_serviceQuantity',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.add, size: 16),
                                          padding: EdgeInsets.zero,
                                          constraints: const BoxConstraints(
                                            minWidth: 32,
                                            minHeight: 32,
                                          ),
                                          onPressed: () => setState(() => _serviceQuantity++),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Text(
                                    '₹$subtotal',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ...cartItems.map(
                              (item) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.service.title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '₹${item.unitPrice} each',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    // Quantity modifier
                                    Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceVariant,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Row(
                                        children: [
                                          IconButton(
                                            icon: const Icon(Icons.remove, size: 16),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () {
                                              ref.read(cartProvider.notifier).updateQuantity(
                                                    item.service.id,
                                                    item.quantity - 1,
                                                  );
                                            },
                                          ),
                                          Text(
                                            '${item.quantity}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(Icons.add, size: 16),
                                            padding: EdgeInsets.zero,
                                            constraints: const BoxConstraints(
                                              minWidth: 32,
                                              minHeight: 32,
                                            ),
                                            onPressed: () {
                                              ref.read(cartProvider.notifier).updateQuantity(
                                                    item.service.id,
                                                    item.quantity + 1,
                                                  );
                                            },
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Text(
                                      '₹${item.totalPrice}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 2. Service Address Card ───────────────────────────────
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
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    color: AppColors.primary,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Service Address',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              TextButton(
                                onPressed: () =>
                                    context.push('/addresses?select=true'),
                                child: Text(
                                  selectedAddress != null ? 'Change' : 'Add New',
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 16),
                          if (selectedAddress != null) ...[
                            Row(
                              children: [
                                Text(
                                  selectedAddress.addressType.toUpperCase(),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                    color: AppColors.primary,
                                  ),
                                ),
                                if (selectedAddress.isDefault) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceVariant,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'DEFAULT',
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              selectedAddress.formattedAddress,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: AppColors.textPrimary,
                                height: 1.4,
                              ),
                            ),
                          ] else ...[
                            InkWell(
                              onTap: () => context.push('/addresses/add'),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceVariant,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.add_location_alt_outlined,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(width: 10),
                                    Text(
                                      'Tap to add your service address',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 3. Date and Time Slot Picker ──────────────────────────
                  Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: const BorderSide(color: AppColors.border, width: 0.5),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: SlotPickerWidget(),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 4. Special Instructions & Phone ───────────────────────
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
                            'Additional Notes',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _notesController,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Special instructions for technician',
                              hintText: 'e.g. Please bring extra wire / Call before arrival',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // ── 5. Payment Summary Breakdown ──────────────────────────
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
                            'Bill Summary',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 14),
                          _BillRow(
                            label: 'Item Total',
                            amount: '₹$subtotal',
                          ),
                          const SizedBox(height: 8),
                          _BillRow(
                            label: 'Safety & Platform Fee',
                            amount: '₹$serviceFee',
                          ),
                          const SizedBox(height: 8),
                          _BillRow(
                            label: 'Taxes (GST 5%)',
                            amount: '₹$taxes',
                          ),
                          const Divider(height: 20),
                          _BillRow(
                            label: 'Total Amount',
                            amount: '₹$grandTotal',
                            isBold: true,
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Advance Deposit (Pay Now):',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryDark,
                                      ),
                                    ),
                                    Text(
                                      '₹$advancePayable',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Balance on Completion:',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      '₹$balancePayable',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),

      // ── Fixed Bottom Booking Bar ──────────────────────────────────────────
      bottomNavigationBar: !hasItems
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              decoration: BoxDecoration(
                color: AppColors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Advance Payable',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '₹$advancePayable',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    child: FilledButton(
                      onPressed: _isLoading ? null : _handlePlaceOrder,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Confirm Booking'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.label,
    required this.amount,
    this.isBold = false,
  });

  final String label;
  final String amount;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isBold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          amount,
          style: TextStyle(
            fontSize: isBold ? 16 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
