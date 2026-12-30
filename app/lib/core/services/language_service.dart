import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

/// App-wide dynamic translation service backed by the Node.js + MySQL cache
/// and Google Cloud Translation API (200+ languages).
class LanguageService extends ChangeNotifier {
  LanguageService._();
  static final LanguageService instance = LanguageService._();

  static const String _langCodeKey = 'agri_language_code';
  static const String _langCachePrefix = 'agri_translations_';

  static const Set<String> _rtlCodes = {'ar', 'ur', 'he', 'fa', 'ps', 'sd'};

  /// Master English strings (mirrored with backend `BASE_STRINGS`).
  static const Map<String, String> _englishDefaults = {
    'app_name': 'EST Agrx',
    'app_tagline': 'Smart Farming • Supply Chain • Agri-Finance',
    'cancel': 'Cancel',
    'save': 'Save',
    'skip': 'Skip',
    'resend': 'Resend',
    'or_divider': 'OR',
    'coming_soon': 'Coming soon',
    'login_title': 'Login',
    'welcome_back': 'Welcome Back',
    'login_subtitle': 'Select your role and sign in with Phone OTP or Google.',
    'select_role': 'Select Role',
    'role_farmer': 'Farmer',
    'role_merchant': 'Merchant',
    'role_other': 'Other',
    'select_country': 'Select Country*',
    'mobile_number': 'Mobile Number*',
    'send_otp': 'Send OTP',
    'enter_otp': 'Enter 6-digit OTP*',
    'verify_login': 'Verify & Login',
    'continue_google': 'Continue with Google',
    'signing_in': 'Signing in...',
    'terms_note':
        'By continuing, you agree to our Terms of Service & Privacy Policy.',
    'onboarding_title': 'Farmer Onboarding',
    'complete_registration': 'Complete Your Registration',
    'preferred_language': 'Preferred Language',
    'full_name': 'Full Name*',
    'create_password': 'Create Password (Optional)',
    'confirm_password': 'Confirm Password (Optional)',
    'save_continue': 'Save & Continue',
    'registration_saved': 'Registration saved successfully!',
    'nav_home': 'Home',
    'nav_field': 'Field',
    'nav_reports': 'Reports',
    'nav_profile': 'Profile',
    'home_title': 'Farm & Crop Monitoring',
    'smart_agri_hub': 'Smart Agriculture Hub',
    'field_mapping': 'Field Mapping',
    'mod_inputs': 'Agriculture Input Utilisation',
    'mod_irrigation': 'Smart Irrigation Monitoring',
    'mod_growth': 'Plant Growth – Daily & Weekly Tracking',
    'mod_health': 'Plant Health Monitoring',
    'mod_readiness': 'Harvest Readiness Assessment',
    'mod_harvest': 'Harvested Quantity & Grade Recording',
    'supply_chain_finance': 'Supply Chain & Agri-Finance',
    'supply_chain': 'Supply Chain',
    'transport_storage': 'Transport & Storage',
    'agri_lending': 'Agri-Lending',
    'credit_loans': 'Credit & Loans',
    'profile_title': 'Profile',
    'country_language': 'Country & Language',
    'my_mapped_fields': 'My Mapped Fields',
    'lending_status': 'Financial & Lending Status',
    'sign_out': 'Sign Out',
  };

  String _languageCode = 'en';
  Map<String, String> _strings = Map<String, String>.from(_englishDefaults);
  bool _isLoading = false;

  String get languageCode => _languageCode;
  bool get isRtl => _rtlCodes.contains(_languageCode.toLowerCase());
  bool get isLoading => _isLoading;
  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  /// Returns translated string for [key], falling back to English.
  String tr(String key) {
    return _strings[key] ?? _englishDefaults[key] ?? key;
  }

  /// Loads saved language & cached map from SharedPreferences on app startup.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString(_langCodeKey) ?? 'en';
    _languageCode = savedCode;

    if (savedCode == 'en') {
      _strings = Map<String, String>.from(_englishDefaults);
    } else {
      final cachedJson = prefs.getString('$_langCachePrefix$savedCode');
      if (cachedJson != null) {
        try {
          final decoded = jsonDecode(cachedJson) as Map<String, dynamic>;
          _strings = {
            ..._englishDefaults,
            ...decoded.map((k, v) => MapEntry(k, v.toString())),
          };
        } catch (_) {
          _strings = Map<String, String>.from(_englishDefaults);
        }
      }
    }
    notifyListeners();
  }

  /// Switches language live: checks local cache first, then fetches from
  /// backend `GET /api/translations/:lang` (MySQL cache + Google Translate).
  Future<void> setLanguage(String code) async {
    final clean = code.trim().toLowerCase();
    if (clean.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langCodeKey, clean);
    _languageCode = clean;

    if (clean == 'en') {
      _strings = Map<String, String>.from(_englishDefaults);
      notifyListeners();
      return;
    }

    // Load offline cache immediately if available
    final cachedJson = prefs.getString('$_langCachePrefix$clean');
    if (cachedJson != null) {
      try {
        final decoded = jsonDecode(cachedJson) as Map<String, dynamic>;
        _strings = {
          ..._englishDefaults,
          ...decoded.map((k, v) => MapEntry(k, v.toString())),
        };
        notifyListeners();
      } catch (_) {}
    }

    // Fetch latest translations from backend
    _isLoading = true;
    notifyListeners();
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/translations/$clean'))
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final map = body['translations'] as Map<String, dynamic>?;
        if (map != null) {
          final normalized = map.map((k, v) => MapEntry(k, v.toString()));
          _strings = {..._englishDefaults, ...normalized};
          await prefs.setString(
            '$_langCachePrefix$clean',
            jsonEncode(normalized),
          );
        }
      }
    } catch (_) {
      // Keep offline cache or English fallback if backend is unreachable.
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
