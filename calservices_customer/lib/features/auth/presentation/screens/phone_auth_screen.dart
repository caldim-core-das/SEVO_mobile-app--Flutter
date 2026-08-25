import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../routing/app_router.dart';
import '../../../../shared/theme/app_colors.dart';
import '../../domain/auth_models.dart';
import '../../domain/auth_notifier.dart';

/// Screen allowing the customer to enter phone number (or email) to receive an OTP.
class PhoneAuthScreen extends ConsumerStatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  ConsumerState<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends ConsumerState<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneFocusNode = FocusNode();
  final _emailFocusNode = FocusNode();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  String _channel = 'phone'; // 'phone' or 'email'

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _phoneFocusNode.dispose();
    _emailFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final identifier = _channel == 'phone'
        ? _phoneController.text.trim()
        : _emailController.text.trim();
    final result = await ref.read(authProvider.notifier).requestOtp(
          identifier: identifier,
          channel: _channel,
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
      final args = OtpVerifyArgs(
        identifier: identifier,
        channel: _channel,
        resendAfterSeconds: result.resendAfterSeconds,
      );
      final uri = Uri(
        path: AppRoutes.otpVerify,
        queryParameters: {
          'identifier': identifier,
          'channel': _channel,
          'resend_after': result.resendAfterSeconds.toString(),
        },
      );
      context.go(uri.toString(), extra: args);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Login / Sign Up'),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.shield_outlined, color: AppColors.primary, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Enter your phone or email to quickly sign in or create an account with OTP',
                          style: TextStyle(fontSize: 12, color: AppColors.primaryDark),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Text('Welcome to CalServices', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  _channel == 'phone'
                      ? 'We will send an OTP via SMS to verify your mobile number.'
                      : 'We will send an OTP via Email to verify your email address.',
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 24),

                // Channel switcher (Phone vs Email)
                Row(
                  children: [
                    ChoiceChip(
                      avatar: const Icon(Icons.phone_android, size: 16),
                      label: const Text('Phone Number'),
                      selected: _channel == 'phone',
                      onSelected: (selected) {
                        if (selected && _channel != 'phone') {
                          setState(() {
                            _channel = 'phone';
                            _formKey.currentState?.reset();
                          });
                          _phoneFocusNode.requestFocus();
                        }
                      },
                    ),
                    const SizedBox(width: 10),
                    ChoiceChip(
                      avatar: const Icon(Icons.email_outlined, size: 16),
                      label: const Text('Email Address'),
                      selected: _channel == 'email',
                      onSelected: (selected) {
                        if (selected && _channel != 'email') {
                          setState(() {
                            _channel = 'email';
                            _formKey.currentState?.reset();
                          });
                          _emailFocusNode.requestFocus();
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                if (_channel == 'phone')
                  TextFormField(
                    key: const ValueKey('phone_input_field'),
                    controller: _phoneController,
                    focusNode: _phoneFocusNode,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.telephoneNumber],
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Mobile Number',
                      hintText: '9876543210',
                      prefixText: '+91 ',
                      counterText: '',
                      prefixIcon: Icon(Icons.phone_android),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter your mobile number';
                      }
                      if (v.trim().length != 10 || !RegExp(r'^[6-9]\d{9}$').hasMatch(v.trim())) {
                        return 'Enter a valid 10-digit Indian mobile number';
                      }
                      return null;
                    },
                  )
                else
                  TextFormField(
                    key: const ValueKey('email_input_field'),
                    controller: _emailController,
                    focusNode: _emailFocusNode,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    enableSuggestions: false,
                    autofillHints: const [AutofillHints.email],
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      hintText: 'name@example.com',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Please enter your email';
                      }
                      if (!RegExp(r'^[\w\.-]+@[\w\.-]+\.\w+$').hasMatch(v.trim())) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),

                const SizedBox(height: 28),
                FilledButton(
                  onPressed: _isLoading ? null : _handleSendOtp,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Send Verification Code'),
                ),

                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 20),

                // Outlined guest / continue without login option
                Center(
                  child: TextButton(
                    onPressed: () => context.go(AppRoutes.home),
                    child: const Text('Continue as Guest'),
                  ),
                ),
                const SizedBox(height: 24),

                Center(
                  child: Text(
                    'By continuing, you agree to our Terms of Service\nand Privacy Policy.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
