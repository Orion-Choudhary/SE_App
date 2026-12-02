import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class UserProfile {
  final int id;
  final String username;
  final String email;
  final int scanCount;
  final int favoriteCount;

  UserProfile({
    required this.id,
    required this.username,
    required this.email,
    this.scanCount = 0,
    this.favoriteCount = 0,
  });

  UserProfile copyWith({
    int? scanCount,
    int? favoriteCount,
  }) {
    return UserProfile(
      id: id,
      username: username,
      email: email,
      scanCount: scanCount ?? this.scanCount,
      favoriteCount: favoriteCount ?? this.favoriteCount,
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) =>
        v is int ? v : (v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0);

    return UserProfile(
      id: parseInt(json['id']),
      username: (json['username'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      scanCount: parseInt(json['scan_count']),
      favoriteCount: parseInt(json['favorite_count']),
    );
  }
}

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  static const String _tokenKey = 'willow_auth_token';
  static const String _userKey = 'willow_user_data';
  static const String _guestKey = 'willow_is_guest';
  static const Duration _authTimeout = Duration(seconds: 12);

  static String get baseUrl => AppConfig.apiBaseUrl;

  String? _token;
  UserProfile? _currentUser;
  bool _initialized = false;
  bool _isGuest = false;

  bool get isAuthenticated => (_token != null && _currentUser != null) || _isGuest;
  bool get isGuest => _isGuest && _token == null;
  String? get token => _token;
  UserProfile? get currentUser => _currentUser;
  bool get isInitialized => _initialized;

  Future<void> continueAsGuest() async {
    _token = null;
    _currentUser = null;
    _isGuest = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
      await prefs.setBool(_guestKey, true);
    } catch (e) {
      debugPrint('Guest session save error: $e');
    }
    notifyListeners();
  }

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);
      final userStr = prefs.getString(_userKey);
      if (_token != null && userStr != null) {
        final decoded = jsonDecode(userStr);
        if (decoded is Map<String, dynamic>) {
          _currentUser = UserProfile.fromJson(decoded);
        }
      }
      if (_token == null) {
        _isGuest = prefs.getBool(_guestKey) ?? false;
      }
    } catch (e) {
      debugPrint('Auth init error: $e');
    } finally {
      _initialized = true;
      notifyListeners();
    }

    // Refresh profile asynchronously without blocking first frame render.
    if (_token != null) {
      unawaited(refreshProfile());
    }
  }

  Map<String, dynamic>? _tryDecodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/register'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': username.trim(),
              'email': email.trim(),
              'password': password,
            }),
          )
          .timeout(_authTimeout);

      final body = _tryDecodeMap(res.body);
      if (res.statusCode == 201 &&
          body != null &&
          body['token'] is String &&
          body['user'] is Map<String, dynamic>) {
        _isGuest = false;
        _token = body['token'] as String;
        _currentUser = UserProfile.fromJson(body['user'] as Map<String, dynamic>);
        await _saveSession();
        notifyListeners();
        return {'success': true, 'message': body['message']};
      }
      return {
        'success': false,
        'error': body?['error'] ?? 'Registration failed (status ${res.statusCode})',
      };
    } on TimeoutException {
      return {'success': false, 'error': 'Connection timed out. Is the Willow server running?'};
    } catch (e) {
      return {'success': false, 'error': 'Cannot connect to Willow server: $e'};
    }
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final res = await http
          .post(
            Uri.parse('$baseUrl/api/auth/login'),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({
              'identifier': identifier.trim(),
              'password': password,
            }),
          )
          .timeout(_authTimeout);

      final body = _tryDecodeMap(res.body);
      if (res.statusCode == 200 &&
          body != null &&
          body['token'] is String &&
          body['user'] is Map<String, dynamic>) {
        _isGuest = false;
        _token = body['token'] as String;
        _currentUser = UserProfile.fromJson(body['user'] as Map<String, dynamic>);
        await _saveSession();
        notifyListeners();
        unawaited(refreshProfile());
        return {'success': true, 'message': body['message'] ?? 'Login successful'};
      }
      return {
        'success': false,
        'error': body?['error'] ?? 'Login failed (status ${res.statusCode})',
      };
    } on TimeoutException {
      return {'success': false, 'error': 'Connection timed out. Is the Willow server running?'};
    } catch (e) {
      return {
        'success': false,
        'error': 'Cannot connect to Willow server. Is the backend running?',
      };
    }
  }

  Future<void> refreshProfile() async {
    if (_token == null) return;
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/api/auth/me'),
        headers: {
          'Authorization': 'Bearer $_token',
          'Content-Type': 'application/json',
        },
      ).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final body = _tryDecodeMap(res.body);
        if (body != null && body['user'] is Map<String, dynamic>) {
          _currentUser = UserProfile.fromJson(body['user'] as Map<String, dynamic>);
          await _saveSession();
          notifyListeners();
        }
      } else if (res.statusCode == 401) {
        await logout();
      }
    } catch (e) {
      debugPrint('Refresh profile error (non-fatal): $e');
    }
  }

  Future<void> updateLocalCounts({int scanDelta = 0, int favoriteDelta = 0}) async {
    if (_currentUser == null) return;
    final nextScans = (_currentUser!.scanCount + scanDelta).clamp(0, 999999);
    final nextFavs = (_currentUser!.favoriteCount + favoriteDelta).clamp(0, 999999);
    _currentUser = _currentUser!.copyWith(
      scanCount: nextScans,
      favoriteCount: nextFavs,
    );
    await _saveSession();
    notifyListeners();
  }

  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    _isGuest = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove(_userKey);
      await prefs.remove(_guestKey);
    } catch (e) {
      debugPrint('Logout cleanup error: $e');
    }
    notifyListeners();
  }

  Future<void> _saveSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_guestKey);
    if (_token != null) {
      await prefs.setString(_tokenKey, _token!);
    }
    if (_currentUser != null) {
      await prefs.setString(
        _userKey,
        jsonEncode({
          'id': _currentUser!.id,
          'username': _currentUser!.username,
          'email': _currentUser!.email,
          'scan_count': _currentUser!.scanCount,
          'favorite_count': _currentUser!.favoriteCount,
        }),
      );
    }
  }
}
