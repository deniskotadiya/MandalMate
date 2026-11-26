import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/country_codes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/country_code_selector.dart';
import '../../auth/presentation/auth_controller.dart';

class ChangePhonePage extends ConsumerStatefulWidget {
  const ChangePhonePage({super.key});

  @override
  ConsumerState<ChangePhonePage> createState() => _ChangePhonePageState();
}

class _ChangePhonePageState extends ConsumerState<ChangePhonePage> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  CountryCode _selectedCountry = kSupportedCountries.first;
  bool _otpSent = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _pendingNewPhoneNumber;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _handleRequestOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final newPhone = '${_selectedCountry.code} ${_phoneController.text.trim()}';
    final currentUserPhone = ref.read(authProvider).user?.phoneNumber ?? '';

    // Check if user entered the same current phone number
    if (newPhone.replaceAll(' ', '') == currentUserPhone.replaceAll(' ', '')) {
      setState(() {
        _errorMessage = 'You entered your current phone number. Please enter a new phone number.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // 1. Check if number is already registered in the app with another account
      final isAvailable = await ref.read(authProvider.notifier).checkPhoneNumberAvailable(newPhone);
      if (!isAvailable) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              '⚠️ This phone number ($newPhone) is already registered with another account in MandalMate. You cannot change to an existing member\'s number.';
        });
        return;
      }

      // 2. Send OTP to the new phone number
      final sent = await ref.read(authProvider.notifier).sendChangePhoneOtp(newPhone);
      if (sent) {
        setState(() {
          _otpSent = true;
          _pendingNewPhoneNumber = newPhone;
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppTheme.primaryGreen,
              content: Text('OTP sent to $newPhone. Enter 123456 to verify.'),
            ),
          );
        }
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Failed to send OTP. Please check the number and try again.';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _handleVerifyAndSave() async {
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter 6-digit OTP')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final success = await ref.read(authProvider.notifier).verifyAndChangePhoneNumber(
            _pendingNewPhoneNumber!,
            otp,
          );

      if (success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primaryGreen,
            content: Text('Phone number changed successfully to $_pendingNewPhoneNumber!'),
          ),
        );
        context.pop();
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Invalid OTP. Please check and try again.';
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Change Phone Number'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Current Number Info Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.lightGreen,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.primaryGreen.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.primaryGreen, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Current Linked Number',
                              style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                          Text(
                            user?.phoneNumber ?? '+91 98765 43210',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              if (!_otpSent) ...[
                const Text(
                  'Enter New Mobile Number',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Select country code and enter your new phone number. It will be verified with OTP.',
                  style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
                ),
                const SizedBox(height: 16),

                // Country selector & Phone input
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'New Phone Number',
                    counterText: '',
                    prefixIcon: CountryCodeSelector(
                      selectedCountry: _selectedCountry,
                      onChanged: (c) => setState(() => _selectedCountry = c),
                    ),
                  ),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Enter phone number';
                    final len = v.trim().length;
                    if (len < _selectedCountry.minLength || len > _selectedCountry.maxLength) {
                      return 'Enter ${_selectedCountry.minLength} digits for ${_selectedCountry.name}';
                    }
                    return null;
                  },
                ),
              ] else ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.softGold,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.mark_email_read, color: AppTheme.accentGold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'OTP code sent to $_pendingNewPhoneNumber',
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _otpSent = false),
                        child: const Text('Edit'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                const Text(
                  'Enter 6-Digit OTP',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                  ),
                  decoration: const InputDecoration(
                    counterText: '',
                    hintText: '• • • • • •',
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Error banner (e.g. if number already registered)
              if (_errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.shade300),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.error_outline, color: AppTheme.alertRed, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppTheme.alertRed, fontSize: 13, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),

              ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : (!_otpSent ? _handleRequestOtp : _handleVerifyAndSave),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : Text(!_otpSent ? 'Verify & Send OTP' : 'Confirm & Update Number'),
              ),
              const SizedBox(height: 24),

              // Helpful test guidance note
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '💡 Quick Testing Tip:',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '• Try entering "+91 9822211111" (Bhavin\'s number) to see the registration block in action.\n• Try entering a fresh number like "+91 9999988888" to verify with OTP (123456) and update.',
                      style: TextStyle(fontSize: 11, color: AppTheme.textDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
