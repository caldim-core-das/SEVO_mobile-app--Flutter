import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routing/app_router.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../../booking/domain/cart_notifier.dart';
import '../../domain/auth_notifier.dart';

/// Screen for entering 6-digit OTP code with countdown timer and resend capability.
class OtpVerifyScreen extends ConsumerStatefulWidget {
  const OtpVerifyScreen({
    super.key,
    required this.identifier,
    required this.channel,
    this.resendAfterSeconds = 60,
  });

  final String identifier;
  final String channel;
  /// Seconds before the user can request a new OTP — from backend's resend_after_seconds.
  final int resendAfterSeconds;

  @override
  ConsumerState<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends ConsumerState<OtpVerifyScreen> {
  final _otpController = TextEditingController();
  bool _isLoading = false;
  int _secondsRemaining = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _secondsRemaining = widget.resendAfterSeconds;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _handleVerify() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter the 6-digit OTP code'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final result = await ref.read(authProvider.notifier).verifyOtp(
          identifier: widget.identifier,
          otp: otp,
          channel: widget.channel,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error!),
          backgroundColor: AppColors.error,
        ),
      );
    } else {
      final user = ref.read(currentUserProvider);
      if (result.isNewUser || (user != null && !user.isProfileComplete)) {
        context.go(AppRoutes.profileComplete);
      } else {
        final pendingAction = ref.read(pendingActionProvider);
        if (pendingAction != null) {
          // Clear pending action
          ref.read(pendingActionProvider.notifier).clear();

          // Execute cart addition
          ref.read(cartProvider.notifier).addService(
                pendingAction.service,
                quantity: pendingAction.quantity,
                notes: pendingAction.notes,
              );

          if (pendingAction.actionType == PendingCartActionType.buy) {
            // Immediate Buy -> open cart
            context.go(AppRoutes.cart);
          } else {
            // Add to Cart -> show confirmation and return to grocery/catalog screen
            final messenger = ScaffoldMessenger.maybeOf(context);
            if (messenger != null) {
              messenger.clearSnackBars();
              messenger.showSnackBar(
                SnackBar(
                  content: Text(
                    '${pendingAction.service.title} added to cart',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: const Color(0xFF0F766E),
                  duration: const Duration(milliseconds: 1400),
                  behavior: SnackBarBehavior.floating,
                  margin: const EdgeInsets.only(
                    bottom: 80,
                    left: 16,
                    right: 16,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              );
            }
            final returnTarget = pendingAction.returnPath ?? AppRoutes.home;
            context.go(returnTarget);
          }
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Logged in successfully!'),
              backgroundColor: AppColors.success,
            ),
          );
          context.go(AppRoutes.home);
        }
      }
    }
  }

  Future<void> _handleResendOtp() async {
    if (_secondsRemaining > 0) return;

    setState(() => _isLoading = true);

    final result = await ref.read(authProvider.notifier).requestOtp(
          identifier: widget.identifier,
          channel: widget.channel,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error!), backgroundColor: AppColors.error),
      );
    } else {
      _startCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New OTP sent successfully'),
          backgroundColor: AppColors.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Verify Code'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Text('Enter verification code', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 8),
              RichText(
                text: TextSpan(
                  style: theme.textTheme.bodyMedium,
                  children: [
                    const TextSpan(text: 'Sent to '),
                    TextSpan(
                      text: (widget.channel == 'phone' || widget.channel == 'sms')
                          ? '+91 ${widget.identifier}'
                          : widget.identifier,
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const TextSpan(text: ' via '),
                    TextSpan(
                      text: (widget.channel == 'phone' || widget.channel == 'sms') ? 'SMS' : 'EMAIL',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // OTP text field
              TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                maxLength: 6,
                autofocus: true,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 12,
                ),
                decoration: const InputDecoration(
                  labelText: '6-digit OTP',
                  hintText: '------',
                  counterText: '',
                ),
                onChanged: (val) {
                  if (val.trim().length == 6) {
                    _handleVerify();
                  }
                },
              ),

              const SizedBox(height: 24),

              // Resend timer row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _secondsRemaining > 0
                        ? 'Resend OTP in ${_secondsRemaining}s'
                        : "Didn't receive code?",
                    style: theme.textTheme.bodySmall,
                  ),
                  TextButton(
                    onPressed: _secondsRemaining > 0 || _isLoading ? null : _handleResendOtp,
                    child: const Text('Resend Code'),
                  ),
                ],
              ),

              const SizedBox(height: 28),
              FilledButton(
                onPressed: _isLoading ? null : _handleVerify,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Verify and Proceed'),
              ),

              const SizedBox(height: 24),
              Center(
                child: TextButton.icon(
                  onPressed: () => context.go(AppRoutes.login),
                  icon: const Icon(Icons.arrow_back, size: 16),
                  label: const Text('Change Number / Email'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
