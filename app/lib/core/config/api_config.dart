import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Centralized API configuration loaded from `app/.env` (public config only)
/// with `--dart-define` taking highest priority for CI/production builds.
///
/// Priority:
/// 1. `--dart-define=API_BASE_URL=...`
/// 2. `API_BASE_URL` in `app/.env`
/// 3. Platform host + `API_PORT` (from `--dart-define=API_PORT=...` or `app/.env`)
class ApiConfig {
  ApiConfig._();

  static const String _defineBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _definePort = String.fromEnvironment('API_PORT');
  static const String _defineGoogleClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  static Map<String, String> _env = const {};

  /// Loads `app/.env` once at app startup (safe no-op if missing in tests).
  static Future<void> load() async {
    try {
      final raw = await rootBundle.loadString('.env');
      final parsed = <String, String>{};
      for (final line in raw.split('\n')) {
        final trimmed = line.trim();
        if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
        final eq = trimmed.indexOf('=');
        if (eq <= 0) continue;
        final key = trimmed.substring(0, eq).trim();
        var value = trimmed.substring(eq + 1).trim();
        if ((value.startsWith('"') && value.endsWith('"')) ||
            (value.startsWith("'") && value.endsWith("'"))) {
          if (value.length >= 2) {
            value = value.substring(1, value.length - 1);
          }
        }
        parsed[key] = value;
      }
      _env = parsed;
    } catch (_) {
      _env = const {};
    }
  }

  static String get _port {
    if (_definePort.isNotEmpty) return _definePort;
    final envPort = (_env['API_PORT'] ?? '').trim();
    if (envPort.isNotEmpty) return envPort;
    return '5002';
  }

  static String get _androidHost {
    final envHost = (_env['ANDROID_API_HOST'] ?? '').trim();
    if (envHost.isNotEmpty) return envHost;
    return '10.0.2.2';
  }

  /// Google OAuth Web Client ID (same public ID as GOOGLE_CLIENT_ID in backend .env).
  static String get googleServerClientId {
    if (_defineGoogleClientId.isNotEmpty) return _defineGoogleClientId;
    return (_env['GOOGLE_SERVER_CLIENT_ID'] ?? '').trim();
  }

  static String get baseUrl {
    if (_defineBaseUrl.isNotEmpty) {
      return _defineBaseUrl;
    }
    final envUrl = (_env['API_BASE_URL'] ?? '').trim();
    if (envUrl.isNotEmpty) {
      return envUrl;
    }
    if (kIsWeb) {
      return 'http://localhost:$_port/api';
    }
    if (Platform.isAndroid) {
      return 'http://$_androidHost:$_port/api';
    }
    // iOS Simulator & macOS desktop
    return 'http://localhost:$_port/api';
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
