import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../../../shared/theme/app_colors.dart';
import '../../../logistics/domain/logistics_providers.dart';
import '../../domain/address_models.dart';
import '../../domain/address_notifier.dart';

/// Screen to create or edit a customer address with live map pin & service zone check.
class AddEditAddressScreen extends ConsumerStatefulWidget {
  const AddEditAddressScreen({
    super.key,
    this.initialAddress,
  });

  final Address? initialAddress;

  @override
  ConsumerState<AddEditAddressScreen> createState() =>
      _AddEditAddressScreenState();
}

class _AddEditAddressScreenState extends ConsumerState<AddEditAddressScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _line1Controller;
  late final TextEditingController _line2Controller;
  late final TextEditingController _landmarkController;
  late final TextEditingController _cityController;
  late final TextEditingController _pincodeController;

  String _addressType = 'home';
  bool _isDefault = false;
  bool _isLoading = false;

  double _currentLat = 12.754598;
  double _currentLng = 77.834477;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    final addr = widget.initialAddress;
    _line1Controller = TextEditingController(text: addr?.addressLine1 ?? '');
    _line2Controller = TextEditingController(text: addr?.addressLine2 ?? '');
    _landmarkController = TextEditingController(text: addr?.landmark ?? '');
    _cityController = TextEditingController(text: addr?.city ?? 'Hosur');
    _pincodeController = TextEditingController(text: addr?.postalCode ?? '635109');
    _addressType = addr?.addressType ?? 'home';
    _isDefault = addr?.isDefault ?? false;
    _currentLat = addr?.latitude ?? 12.754598;
    _currentLng = addr?.longitude ?? 77.834477;
  }

  @override
  void dispose() {
    _mapController?.dispose();
    _line1Controller.dispose();
    _line2Controller.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final newAddress = Address(
      id: widget.initialAddress?.id ?? 0,
      addressLine1: _line1Controller.text.trim(),
      addressLine2: _line2Controller.text.trim().isEmpty
          ? null
          : _line2Controller.text.trim(),
      landmark: _landmarkController.text.trim().isEmpty
          ? null
          : _landmarkController.text.trim(),
      city: _cityController.text.trim(),
      postalCode: _pincodeController.text.trim(),
      addressType: _addressType,
      latitude: _currentLat,
      longitude: _currentLng,
      isDefault: _isDefault,
    );

    final String? error;
    if (widget.initialAddress == null) {
      error = await ref
          .read(addressListProvider.notifier)
          .addAddress(newAddress);
    } else {
      error = await ref
          .read(addressListProvider.notifier)
          .updateAddress(newAddress);
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: AppColors.error),
      );
    } else {
      if (_isDefault || ref.read(selectedAddressProvider) == null) {
        ref.read(selectedAddressProvider.notifier).state = newAddress;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Address saved successfully!'),
          backgroundColor: AppColors.success,
        ),
      );
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentPincode = _pincodeController.text.trim();
    final serviceabilityAsync = currentPincode.length == 6
        ? ref.watch(serviceabilityProvider(currentPincode))
        : null;

    final targetPos = LatLng(_currentLat, _currentLng);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.initialAddress == null ? 'Add New Address' : 'Edit Address',
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Map Location Pin Picker Card
                Container(
                  height: 160,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: targetPos,
                          zoom: 14.5,
                        ),
                        onMapCreated: (c) => _mapController = c,
                        onTap: (latLng) {
                          setState(() {
                            _currentLat = latLng.latitude;
                            _currentLng = latLng.longitude;
                          });
                        },
                        markers: {
                          Marker(
                            markerId: const MarkerId('address_pin'),
                            position: targetPos,
                            draggable: true,
                            onDragEnd: (newPos) {
                              setState(() {
                                _currentLat = newPos.latitude;
                                _currentLng = newPos.longitude;
                              });
                            },
                          ),
                        },
                        myLocationButtonEnabled: false,
                        zoomControlsEnabled: false,
                      ),
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.touch_app, size: 12, color: Colors.white),
                              SizedBox(width: 4),
                              Text(
                                'Tap to pin service location',
                                style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Address Type Chips
                Text(
                  'Address Type',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    ChoiceChip(
                      avatar: const Icon(Icons.home_outlined, size: 16),
                      label: const Text('Home'),
                      selected: _addressType == 'home',
                      onSelected: (val) {
                        if (val) setState(() => _addressType = 'home');
                      },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      avatar: const Icon(Icons.business_outlined, size: 16),
                      label: const Text('Work'),
                      selected: _addressType == 'work',
                      onSelected: (val) {
                        if (val) setState(() => _addressType = 'work');
                      },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      avatar: const Icon(Icons.location_on_outlined, size: 16),
                      label: const Text('Other'),
                      selected: _addressType == 'other',
                      onSelected: (val) {
                        if (val) setState(() => _addressType = 'other');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Flat / House / Building
                TextFormField(
                  controller: _line1Controller,
                  decoration: const InputDecoration(
                    labelText: 'Flat / House No., Floor, Building *',
                    hintText: 'e.g. Flat 302, Prestige Tower',
                    prefixIcon: Icon(Icons.apartment_outlined),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Please enter house/building info'
                      : null,
                ),
                const SizedBox(height: 16),

                // Street / Area
                TextFormField(
                  controller: _line2Controller,
                  decoration: const InputDecoration(
                    labelText: 'Street, Sector, Area',
                    hintText: 'e.g. 12th Main, Indiranagar',
                    prefixIcon: Icon(Icons.signpost_outlined),
                  ),
                ),
                const SizedBox(height: 16),

                // Landmark
                TextFormField(
                  controller: _landmarkController,
                  decoration: const InputDecoration(
                    labelText: 'Nearby Landmark (Optional)',
                    hintText: 'e.g. Near Metro Station',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                ),
                const SizedBox(height: 16),

                // City & Pincode Row
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _cityController,
                        decoration: const InputDecoration(
                          labelText: 'City *',
                          prefixIcon: Icon(Icons.location_city_outlined),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Required'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _pincodeController,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        decoration: const InputDecoration(
                          labelText: 'PIN Code *',
                          counterText: '',
                          prefixIcon: Icon(Icons.pin_drop_outlined),
                        ),
                        onChanged: (v) => setState(() {}),
                        validator: (v) {
                          if (v == null || v.trim().length != 6) {
                            return 'Enter 6-digit PIN';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),

                // Live Serviceability Status Banner
                if (serviceabilityAsync != null) ...[
                  const SizedBox(height: 14),
                  serviceabilityAsync.when(
                    loading: () => Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Checking service availability...',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    error: (error, stackTrace) => const SizedBox.shrink(),
                    data: (result) => Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: result.isServiceable
                            ? AppColors.surfaceVariant
                            : AppColors.errorLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            result.isServiceable
                                ? Icons.verified_rounded
                                : Icons.error_outline_rounded,
                            size: 18,
                            color: result.isServiceable
                                ? AppColors.primary
                                : AppColors.error,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              result.message,
                              style: TextStyle(
                                fontSize: 12,
                                color: result.isServiceable
                                    ? AppColors.primaryDark
                                    : AppColors.error,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 20),

                // Set as default address switch
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Make this my default address',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Used automatically during service checkout',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  value: _isDefault,
                  onChanged: (val) => setState(() => _isDefault = val),
                ),

                const SizedBox(height: 32),

                // Save button
                FilledButton(
                  onPressed: _isLoading ? null : _handleSave,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Save Address'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
