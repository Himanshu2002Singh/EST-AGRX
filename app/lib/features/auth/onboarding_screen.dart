import 'package:flutter/material.dart';
import '../../core/data/countries.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/language_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/country_picker_sheet.dart';
import '../../core/widgets/farm_hero_banner.dart';

/// Farmer Onboarding Screen incorporating the meeting requirements:
/// - Auto-fills Full Name (from Google login) or Country + Mobile (from Phone OTP)
/// - Country-driven Language selector (always includes English)
/// - Saves onboarding profile to MySQL via Sequelize backend
/// - Keeps Skip button for demo convenience.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.onRegistrationComplete,
  });

  final VoidCallback onRegistrationComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  CountryOption? _selectedCountry;
  LanguageOption _selectedLanguage = englishLanguage;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = AuthService.instance.currentUser;
    if (user != null) {
      if (user.fullName.isNotEmpty) {
        _fullNameController.text = user.fullName;
      }
      if (user.phoneNumber.isNotEmpty) {
        _mobileController.text = user.phoneNumber;
      }
      if (user.countryIsoCode.isNotEmpty) {
        _selectedCountry = findCountryByIso(user.countryIsoCode);
      } else if (user.dialCode.isNotEmpty) {
        _selectedCountry = findCountryByDialCode(user.dialCode);
      }
      final available = _availableLanguages;
      _selectedLanguage = available.firstWhere(
        (lang) => lang.code == user.languageCode,
        orElse: () => englishLanguage,
      );
    }
  }

  List<LanguageOption> get _availableLanguages {
    if (_selectedCountry == null) return const [englishLanguage];
    return _selectedCountry!.languages;
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _openCountryPicker() async {
    final picked = await showCountryPickerSheet(
      context,
      selectedCountry: _selectedCountry,
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedCountry = picked;
        if (!picked.languages.any((l) => l.code == _selectedLanguage.code)) {
          _selectedLanguage = englishLanguage;
        }
      });
    }
  }

  Future<void> _handleRegister() async {
    if (_selectedCountry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your country.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      await AuthService.instance.completeOnboarding(
        fullName: _fullNameController.text.trim(),
        countryName: _selectedCountry!.name,
        countryIsoCode: _selectedCountry!.isoCode,
        dialCode: _selectedCountry!.dialCode,
        phoneNumber: _mobileController.text.replaceAll(' ', '').trim(),
        languageCode: _selectedLanguage.code,
        languageName: _selectedLanguage.name,
        password: _passwordController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Registration saved successfully!'),
          backgroundColor: AppColors.primaryGreen,
        ),
      );
      widget.onRegistrationComplete();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final languages = _availableLanguages;

    return Scaffold(
      backgroundColor: AppColors.surfaceWhite,
      appBar: AppBar(
        title: const Text('Farmer Onboarding'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FarmHeroBanner(
                subtitle: 'Complete Your Registration',
                height: 132,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Multi-country Dropdown
                      InkWell(
                        onTap: _openCountryPicker,
                        borderRadius: BorderRadius.circular(10),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 13,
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

                      // 2. Country-based Language Selector (Meeting requirement)
                      DropdownButtonFormField<String>(
                        initialValue: _selectedLanguage.code,
                        decoration: const InputDecoration(
                          prefixIcon: Icon(
                            Icons.translate_rounded,
                            color: AppColors.primaryGreen,
                            size: 20,
                          ),
                          labelText: 'Preferred Language',
                        ),
                        items: languages
                            .map(
                              (lang) => DropdownMenuItem<String>(
                                value: lang.code,
                                child: Text(lang.name),
                              ),
                            )
                            .toList(),
                        onChanged: (code) {
                          if (code == null) return;
                          final picked = languages.firstWhere(
                            (l) => l.code == code,
                            orElse: () => englishLanguage,
                          );
                          setState(() => _selectedLanguage = picked);
                          LanguageService.instance.setLanguage(picked.code);
                        },
                      ),
                      const SizedBox(height: 12),

                      // 3. Full Name* (auto-filled from Google login)
                      TextFormField(
                        controller: _fullNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          hintText: 'Full Name*',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Full Name is required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // 4. Mobile Number* (auto-filled from Phone OTP login)
                      TextFormField(
                        controller: _mobileController,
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
                        validator: (value) {
                          if (value == null || value.trim().length < 6) {
                            return 'Enter a valid mobile number';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // 5. Create Password (Optional)
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Create Password (Optional)',
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(
                                () => _obscurePassword = !_obscurePassword,
                              );
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value != null &&
                              value.isNotEmpty &&
                              value.length < 6) {
                            return 'Password must be at least 6 characters';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),

                      // 6. Confirm Password (Optional)
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscureConfirmPassword,
                        decoration: InputDecoration(
                          hintText: 'Confirm Password (Optional)',
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(
                                () => _obscureConfirmPassword =
                                    !_obscureConfirmPassword,
                              );
                            },
                            icon: Icon(
                              _obscureConfirmPassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (_passwordController.text.isNotEmpty &&
                              value != _passwordController.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),

                      // 7. Register Primary Button
                      ElevatedButton(
                        onPressed: _isSaving ? null : _handleRegister,
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.3,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save & Continue'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
