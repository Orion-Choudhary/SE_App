import 'package:flutter/foundation.dart';

/// Shared application configuration and environment overrides.
class AppConfig {
  AppConfig._();

  static const String appTagline = 'Willow Food Safety Scanner';
  static const String appVersion = '1.0.0';

  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  /// Resolves the backend API base URL, honoring `--dart-define=API_BASE_URL=...`
  /// and falling back to the standard emulator/loopback host for the current platform.
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) {
      return _envApiBaseUrl.endsWith('/')
          ? _envApiBaseUrl.substring(0, _envApiBaseUrl.length - 1)
          : _envApiBaseUrl;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000';
    }
    return 'http://127.0.0.1:5000';
  }
}
