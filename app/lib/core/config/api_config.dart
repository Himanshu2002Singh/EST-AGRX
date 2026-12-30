import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';

/// Centralized API configuration.
/// Override at build/run time with:
/// `flutter run --dart-define=API_BASE_URL=http://YOUR_IP:5000/api`
class ApiConfig {
  ApiConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Google OAuth Web Client ID (same as GOOGLE_CLIENT_ID in backend .env).
  static const String googleServerClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static String get baseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }
    if (kIsWeb) {
      return 'http://localhost:5001/api';
    }
    if (Platform.isAndroid) {
      // Android Emulator maps host localhost to 10.0.2.2
      return 'http://192.168.1.10:5001/api';
    }
    // iOS Simulator & macOS desktop
    return 'http://localhost:5001/api';
  }

  /// Resolves relative backend media paths like `/uploads/foo.jpg` into full URLs.
  static String resolveMediaUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    final root = baseUrl.endsWith('/api')
        ? baseUrl.substring(0, baseUrl.length - 4)
        : baseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return '$root$cleanPath';
  }
}
