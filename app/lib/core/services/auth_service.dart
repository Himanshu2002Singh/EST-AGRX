import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';

class AuthUser {
  const AuthUser({
    required this.id,
    required this.role,
    required this.authProvider,
    required this.fullName,
    required this.countryName,
    required this.countryIsoCode,
    required this.dialCode,
    required this.phoneNumber,
    required this.languageCode,
    required this.languageName,
    required this.isOnboarded,
    this.email,
    this.avatarUrl,
    this.farmerScale,
    this.landOwnership,
    this.farmingTypes = const [],
    this.farmingTypeOther = '',
    this.merchantTypes = const [],
    this.businessName = '',
    this.businessAddress = '',
    this.categoriesCompleted = false,
  });

  final int id;
  final String role;
  final String authProvider; // 'google' | 'phone_otp'
  final String fullName;
  final String? email;
  final String? avatarUrl;
  final String countryName;
  final String countryIsoCode;
  final String dialCode;
  final String phoneNumber;
  final String languageCode;
  final String languageName;
  final bool isOnboarded;
  final String? farmerScale; // 'small' | 'big'
  final String? landOwnership; // 'own' | 'leased'
  final List<String> farmingTypes;
  final String farmingTypeOther;
  final List<String> merchantTypes;
  final String businessName;
  final String businessAddress;
  final bool categoriesCompleted;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    List<String> parseList(dynamic raw) {
      if (raw is List) {
        return raw.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return AuthUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      role: (json['role'] as String?) ?? 'farmer',
      authProvider: (json['authProvider'] as String?) ?? 'google',
      fullName: (json['fullName'] as String?) ?? '',
      email: json['email'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      countryName: (json['countryName'] as String?) ?? '',
      countryIsoCode: (json['countryIsoCode'] as String?) ?? '',
      dialCode: (json['dialCode'] as String?) ?? '',
      phoneNumber: (json['phoneNumber'] as String?) ?? '',
      languageCode: (json['languageCode'] as String?) ?? 'en',
      languageName: (json['languageName'] as String?) ?? 'English',
      isOnboarded: json['isOnboarded'] == true,
      farmerScale: json['farmerScale'] as String?,
      landOwnership: json['landOwnership'] as String?,
      farmingTypes: parseList(json['farmingTypes']),
      farmingTypeOther: (json['farmingTypeOther'] as String?) ?? '',
      merchantTypes: parseList(json['merchantTypes']),
      businessName: (json['businessName'] as String?) ?? '',
      businessAddress: (json['businessAddress'] as String?) ?? '',
      categoriesCompleted: json['categoriesCompleted'] == true,
    );
  }
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class SendOtpResult {
  const SendOtpResult({
    required this.message,
  });

  final String message;
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  /// Live backend mode by default (set `--dart-define=DEMO_MODE=true` for offline demo).
  static const bool demoMode = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: false,
  );

  static const String _tokenKey = 'agri_auth_token';

  AuthUser? _currentUser;
  String? _token;

  AuthUser? get currentUser => _currentUser;
  String? get token => _token;
  bool get isLoggedIn => _token != null && _currentUser != null;

  GoogleSignIn _createGoogleSignIn() {
    return GoogleSignIn(
      scopes: const ['email', 'profile'],
      serverClientId: ApiConfig.googleServerClientId.isEmpty
          ? null
          : ApiConfig.googleServerClientId,
    );
  }

  Future<void> _saveToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<String?> _loadToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_tokenKey);
    return _token;
  }

  Future<void> signOut() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    try {
      await _createGoogleSignIn().signOut();
    } catch (_) {
      // Ignore Google sign-out errors if user logged in via phone OTP.
    }
  }

  Map<String, String> _headers({bool withAuth = false}) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth && _token != null) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> body = {};
    try {
      body = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw AuthException(
        'Unexpected server response (${response.statusCode}).',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = (body['message'] as String?) ??
        'Request failed (${response.statusCode}).';
    throw AuthException(message);
  }

  /// Checks stored JWT against GET /api/auth/me on Splash Screen.
  Future<AuthUser?> restoreSession() async {
    if (demoMode) return null;
    final token = await _loadToken();
    if (token == null || token.isEmpty) return null;

    try {
      final response = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/auth/me'),
            headers: _headers(withAuth: true),
          )
          .timeout(const Duration(seconds: 6));

      final data = _decodeResponse(response);
      final userJson = data['user'] as Map<String, dynamic>?;
      if (userJson == null) return null;
      _currentUser = AuthUser.fromJson(userJson);
      return _currentUser;
    } catch (_) {
      return null;
    }
  }

  /// POST /api/auth/send-otp
  Future<SendOtpResult> sendOtp({
    required String dialCode,
    required String phoneNumber,
  }) async {
    if (demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      return SendOtpResult(
        message: 'OTP sent to $dialCode $phoneNumber.',
      );
    }
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/send-otp'),
            headers: _headers(),
            body: jsonEncode({
              'dialCode': dialCode,
              'phoneNumber': phoneNumber,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response);
      return SendOtpResult(
        message: (data['message'] as String?) ?? 'OTP sent successfully.',
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(
        'Cannot reach backend at ${ApiConfig.baseUrl}. Make sure Node server is running.',
      );
    }
  }

  /// POST /api/auth/verify-otp
  Future<AuthUser> verifyOtp({
    required String role,
    required String countryName,
    required String countryIsoCode,
    required String dialCode,
    required String phoneNumber,
    required String otp,
  }) async {
    if (demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      await _saveToken('demo_otp_token');
      _currentUser = AuthUser(
        id: 1,
        role: role,
        authProvider: 'phone_otp',
        fullName: '',
        countryName: countryName,
        countryIsoCode: countryIsoCode,
        dialCode: dialCode,
        phoneNumber: phoneNumber,
        languageCode: 'en',
        languageName: 'English',
        isOnboarded: false,
      );
      return _currentUser!;
    }
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/verify-otp'),
            headers: _headers(),
            body: jsonEncode({
              'role': role,
              'countryName': countryName,
              'countryIsoCode': countryIsoCode,
              'dialCode': dialCode,
              'phoneNumber': phoneNumber,
              'otp': otp,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response);
      await _saveToken(data['token'] as String);
      _currentUser = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
      return _currentUser!;
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(
        'Cannot reach backend at ${ApiConfig.baseUrl}. Make sure Node server is running.',
      );
    }
  }

  /// Real Google Sign-In -> POST /api/auth/google
  Future<AuthUser> signInWithGoogle({required String role}) async {
    if (demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await _saveToken('demo_google_token');
      _currentUser = AuthUser(
        id: 1,
        role: role,
        authProvider: 'google',
        fullName: 'Alex Rivera',
        email: 'farmer@estagrx.com',
        countryName: '',
        countryIsoCode: '',
        dialCode: '',
        phoneNumber: '',
        languageCode: 'en',
        languageName: 'English',
        isOnboarded: false,
      );
      return _currentUser!;
    }
    final googleSignIn = _createGoogleSignIn();
    GoogleSignInAccount? account;
    try {
      account = await googleSignIn.signIn();
    } on PlatformException catch (e) {
      if (e.code == 'sign_in_failed' && (e.message ?? '').contains('10')) {
        throw AuthException(
          'Google Sign-In config error (code 10): Add your Android package name (com.example.app) and debug SHA-1 in Google Cloud Console.',
        );
      }
      throw AuthException('Google Sign-In failed: ${e.message ?? e.code}');
    }
    if (account == null) {
      throw AuthException('Google Sign-In was cancelled.');
    }

    final auth = await account.authentication;
    final idToken = auth.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw AuthException(
        'Google ID token missing. Configure GOOGLE_SERVER_CLIENT_ID.',
      );
    }

    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/google'),
            headers: _headers(),
            body: jsonEncode({
              'idToken': idToken,
              'role': role,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response);
      await _saveToken(data['token'] as String);
      _currentUser = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
      return _currentUser!;
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(
        'Cannot reach backend at ${ApiConfig.baseUrl}. Make sure Node server is running.',
      );
    }
  }

  /// POST /api/auth/onboarding (Protected by Bearer JWT)
  Future<AuthUser> completeOnboarding({
    required String fullName,
    required String countryName,
    required String countryIsoCode,
    required String dialCode,
    required String phoneNumber,
    required String languageCode,
    required String languageName,
    String? password,
  }) async {
    if (demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      _currentUser = AuthUser(
        id: _currentUser?.id ?? 1,
        role: _currentUser?.role ?? 'farmer',
        authProvider: _currentUser?.authProvider ?? 'phone_otp',
        fullName: fullName,
        email: _currentUser?.email,
        countryName: countryName,
        countryIsoCode: countryIsoCode,
        dialCode: dialCode,
        phoneNumber: phoneNumber,
        languageCode: languageCode,
        languageName: languageName,
        isOnboarded: true,
      );
      return _currentUser!;
    }
    await _loadToken();
    try {
      final response = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/auth/onboarding'),
            headers: _headers(withAuth: true),
            body: jsonEncode({
              'fullName': fullName,
              'countryName': countryName,
              'countryIsoCode': countryIsoCode,
              'dialCode': dialCode,
              'phoneNumber': phoneNumber,
              'languageCode': languageCode,
              'languageName': languageName,
              if (password != null && password.isNotEmpty) 'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response);
      _currentUser = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
      return _currentUser!;
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(
        'Cannot reach backend at ${ApiConfig.baseUrl}. Make sure Node server is running.',
      );
    }
  }

  /// PUT /api/auth/categories (Protected by Bearer JWT)
  /// Saves Farmer sub-categories (scale, ownership, farming types) or
  /// Merchant sub-categories (4 types + optional business details).
  Future<AuthUser> updateCategories({
    String? farmerScale,
    String? landOwnership,
    List<String>? farmingTypes,
    String? farmingTypeOther,
    List<String>? merchantTypes,
    String? businessName,
    String? businessAddress,
  }) async {
    if (demoMode) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final cur = _currentUser;
      _currentUser = AuthUser(
        id: cur?.id ?? 1,
        role: cur?.role ?? 'farmer',
        authProvider: cur?.authProvider ?? 'phone_otp',
        fullName: cur?.fullName ?? '',
        email: cur?.email,
        avatarUrl: cur?.avatarUrl,
        countryName: cur?.countryName ?? '',
        countryIsoCode: cur?.countryIsoCode ?? '',
        dialCode: cur?.dialCode ?? '',
        phoneNumber: cur?.phoneNumber ?? '',
        languageCode: cur?.languageCode ?? 'en',
        languageName: cur?.languageName ?? 'English',
        isOnboarded: cur?.isOnboarded ?? true,
        farmerScale: farmerScale ?? cur?.farmerScale,
        landOwnership: landOwnership ?? cur?.landOwnership,
        farmingTypes: farmingTypes ?? cur?.farmingTypes ?? const [],
        farmingTypeOther: farmingTypeOther ?? cur?.farmingTypeOther ?? '',
        merchantTypes: merchantTypes ?? cur?.merchantTypes ?? const [],
        businessName: businessName ?? cur?.businessName ?? '',
        businessAddress: businessAddress ?? cur?.businessAddress ?? '',
        categoriesCompleted: true,
      );
      return _currentUser!;
    }

    await _loadToken();
    final payload = <String, dynamic>{};
    if (farmerScale != null) payload['farmerScale'] = farmerScale;
    if (landOwnership != null) payload['landOwnership'] = landOwnership;
    if (farmingTypes != null) payload['farmingTypes'] = farmingTypes;
    if (farmingTypeOther != null) {
      payload['farmingTypeOther'] = farmingTypeOther;
    }
    if (merchantTypes != null) payload['merchantTypes'] = merchantTypes;
    if (businessName != null) payload['businessName'] = businessName;
    if (businessAddress != null) payload['businessAddress'] = businessAddress;

    try {
      final response = await http
          .put(
            Uri.parse('${ApiConfig.baseUrl}/auth/categories'),
            headers: _headers(withAuth: true),
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeResponse(response);
      _currentUser = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
      return _currentUser!;
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(
        'Cannot reach backend at ${ApiConfig.baseUrl}. Make sure Node server is running.',
      );
    }
  }
}
