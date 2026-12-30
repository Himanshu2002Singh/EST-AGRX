import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/data/countries.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/language_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/country_picker_sheet.dart';
import '../../core/widgets/farm_hero_banner.dart';
import '../../core/widgets/google_logo_painter.dart';

/// Login Screen incorporating the meeting requirements:
/// 1. Role selector (Farmer, Merchant, Other)
/// 2. Dual Login: Mobile Number + OTP AND Continue with Google
/// 3. Wired directly to the Node.js + MySQL + Sequelize backend.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.onAuthSuccess,
  });

  final ValueChanged<AuthUser> onAuthSuccess;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();

  String _selectedRole = 'farmer';
  CountryOption? _selectedCountry;
  bool _otpSent = false;
  bool _isSendingOtp = false;
  bool _isVerifyingOtp = false;
  bool _isGoogleSigningIn = false;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    super.dispose();
  }

  void _showSnack(String message, {Color color = AppColors.primaryGreen}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  Future<void> _pickCountry() async {
    final picked = await showCountryPickerSheet(
      context,
      selectedCountry: _selectedCountry,
    );
    if (picked != null && mounted) {
      setState(() => _selectedCountry = picked);
    }
  }

  Future<void> _handleSendOtp() async {
    if (_selectedCountry == null) {
      _showSnack('Please select your country first.', color: AppColors.warning);
      return;
    }
    final phone = _phoneController.text.replaceAll(' ', '').trim();
    if (phone.length < 6) {
      _showSnack('Please enter a valid mobile number.', color: AppColors.warning);
      return;
    }

    setState(() => _isSendingOtp = true);
    try {
      final result = await AuthService.instance.sendOtp(
        dialCode: _selectedCountry!.dialCode,
        phoneNumber: phone,
      );
      if (!mounted) return;
      setState(() {
        _otpSent = true;
      });
      _showSnack(result.message);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isSendingOtp = false);
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (_selectedCountry == null) {
      _showSnack('Please select your country.', color: AppColors.warning);
      return;
    }
    final phone = _phoneController.text.replaceAll(' ', '').trim();
    final otp = _otpController.text.trim();
    if (otp.length != 6) {
      _showSnack('Please enter the 6-digit OTP.', color: AppColors.warning);
      return;
    }

    setState(() => _isVerifyingOtp = true);
    try {
      final user = await AuthService.instance.verifyOtp(
        role: _selectedRole,
        countryName: _selectedCountry!.name,
        countryIsoCode: _selectedCountry!.isoCode,
        dialCode: _selectedCountry!.dialCode,
        phoneNumber: phone,
        otp: otp,
      );
      if (!mounted) return;
      widget.onAuthSuccess(user);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isVerifyingOtp = false);
    }
  }

  Future<void> _handleGoogleLogin() async {
    if (_isGoogleSigningIn) return;
    setState(() => _isGoogleSigningIn = true);
    try {
      final user = await AuthService.instance.signInWithGoogle(
        role: _selectedRole,
      );
      if (!mounted) return;
      widget.onAuthSuccess(user);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString(), color: AppColors.error);
    } finally {
      if (mounted) setState(() => _isGoogleSigningIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = _isSendingOtp || _isVerifyingOtp || _isGoogleSigningIn;
    final lang = LanguageService.instance;

    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      appBar: AppBar(
        title: Text(lang.tr('login_title')),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FarmHeroBanner(height: 144),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      lang.tr('welcome_back'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lang.tr('login_subtitle'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 1. Role Selector (Meeting requirement: Farmer / Merchant / Other)
                    Text(
                      lang.tr('select_role'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _RoleChip(
                          label: lang.tr('role_farmer'),
                          icon: Icons.agriculture_rounded,
                          selected: _selectedRole == 'farmer',
                          onTap: () => setState(() => _selectedRole = 'farmer'),
                        ),
                        const SizedBox(width: 8),
                        _RoleChip(
                          label: lang.tr('role_merchant'),
                          icon: Icons.storefront_rounded,
                          selected: _selectedRole == 'merchant',
                          onTap: () =>
                              setState(() => _selectedRole = 'merchant'),
                        ),
                        const SizedBox(width: 8),
                        _RoleChip(
                          label: lang.tr('role_other'),
                          icon: Icons.local_shipping_rounded,
                          selected: _selectedRole == 'other',
                          onTap: () => setState(() => _selectedRole = 'other'),
                        ),
                      ],
                    ),
                    if (_selectedRole != 'farmer') ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.subtleGreenTint,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Text(
                          _selectedRole == 'merchant'
                              ? 'Merchant (Buyer & Seller) dashboard is coming soon. You can still sign in to reserve your role.'
                              : 'Logistics & other partner roles are coming soon. You can still sign in to reserve your role.',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),

                    // 2. Country Selector
                    InkWell(
                      onTap: _pickCountry,
                      borderRadius: BorderRadius.circular(10),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          suffixIcon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        child: Row(
                          children: [
                            if (_selectedCountry != null) ...[
                              Text(
                                _selectedCountry!.flag,
                                style: const TextStyle(fontSize: 20),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _selectedCountry!.name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                            ] else ...[
                              const Icon(
                                Icons.public_rounded,
                                size: 20,
                                color: AppColors.textHint,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Select Country*',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textHint,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 3. Mobile Number + Send OTP
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        hintText: 'Mobile Number*',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 14, right: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedCountry?.dialCode ?? '+Code',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _selectedCountry != null
                                      ? AppColors.textPrimary
                                      : AppColors.textHint,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 1,
                                height: 22,
                                color: AppColors.borderLight,
                              ),
                            ],
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 0,
                          minHeight: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    if (!_otpSent)
                      ElevatedButton(
                        onPressed: isBusy ? null : _handleSendOtp,
                        child: _isSendingOtp
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Send OTP'),
                      )
                    else ...[
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _otpController,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              decoration: const InputDecoration(
                                hintText: 'Enter 6-digit OTP*',
                                counterText: '',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: isBusy ? null : _handleSendOtp,
                            child: const Text('Resend'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton(
                        onPressed: isBusy ? null : _handleVerifyOtp,
                        child: _isVerifyingOtp
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Verify & Login'),
                      ),
                    ],

                    const SizedBox(height: 20),
                    Row(
                      children: [
                        const Expanded(child: Divider(color: AppColors.divider)),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'OR',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: AppColors.divider)),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 4. Continue with Google Button
                    Material(
                      color: AppColors.surfaceWhite,
                      borderRadius: BorderRadius.circular(12),
                      elevation: 2,
                      shadowColor: Colors.black.withValues(alpha: 0.10),
                      child: InkWell(
                        onTap: isBusy ? null : _handleGoogleLogin,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.borderLight,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isGoogleSigningIn)
                                const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: AppColors.primaryGreen,
                                  ),
                                )
                              else
                                const GoogleLogo(size: 22),
                              const SizedBox(width: 14),
                              Text(
                                _isGoogleSigningIn
                                    ? 'Signing in...'
                                    : 'Continue with Google',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'By continuing, you agree to our Terms of Service & Privacy Policy.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textHint,
                      ),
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

class _RoleChip extends StatelessWidget {
  const _RoleChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? AppColors.primaryGreen : AppColors.surfaceWhite,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? AppColors.primaryGreen : AppColors.borderLight,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? Colors.white : AppColors.primaryGreen,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textPrimary,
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
