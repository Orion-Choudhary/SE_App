import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../model/scan_model.dart';
import 'auth_service.dart';

class IngredientScannerService {
  static final IngredientScannerService _instance =
      IngredientScannerService._internal();
  factory IngredientScannerService() => _instance;
  IngredientScannerService._internal();

  static String get baseUrl => AppConfig.apiBaseUrl;
  static const Duration _standardTimeout = Duration(seconds: 20);
  static const Duration _aiTimeout = Duration(seconds: 45);
  static final ValueNotifier<int> historyVersion = ValueNotifier<int>(0);
  final AuthService _auth = AuthService();

  Future<List<ScanHistoryItem>>? _inFlightHistory;

  /// Scope local scan history per authenticated user ID or guest session.
  String get _localHistoryKey {
    final userId = _auth.currentUser?.id;
    if (userId != null && userId > 0) {
      return 'willow_local_scan_history_u_$userId';
    }
    return 'willow_local_scan_history_guest';
  }

  Map<String, String> _headers() {
    final map = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_auth.token != null) {
      map['Authorization'] = 'Bearer ${_auth.token}';
    }
    return map;
  }

  Map<String, dynamic>? _tryDecodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<http.MultipartFile> _buildImageMultipartFile(XFile imageFile) async {
    final filename =
        imageFile.name.trim().isNotEmpty ? imageFile.name.trim() : 'upload.jpg';
    if (kIsWeb) {
      final bytes = await imageFile.readAsBytes();
      return http.MultipartFile.fromBytes('image', bytes, filename: filename);
    }
    return http.MultipartFile.fromPath('image', imageFile.path, filename: filename);
  }

  Future<ProductAnalysis> _finalizeScanResult(ProductAnalysis analysis) async {
    final localId = await _recordLocalScan(analysis);
    final resolved = (analysis.scanId == null && localId != null)
        ? analysis.copyWith(scanId: localId)
        : analysis;
    if (_auth.token != null) {
      unawaited(_auth.updateLocalCounts(scanDelta: 1));
    }
    historyVersion.value++;
    return resolved;
  }

  /// Deterministic classification against FSSAI database.
  Future<ProductAnalysis?> analyze({
    required String productName,
    required List<String> ingredients,
    String? fssaiNumber,
    String? category,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/analyze');
      final res = await http
          .post(
            uri,
            headers: _headers(),
            body: jsonEncode({
              'product_name': productName,
              'ingredients': ingredients,
              'fssai_number': fssaiNumber,
              'category': category,
            }),
          )
          .timeout(_standardTimeout);

      if (res.statusCode == 200) {
        final data = _tryDecodeMap(res.body);
        if (data == null) return null;
        return await _finalizeScanResult(ProductAnalysis.fromJson(data));
      }
      debugPrint('Analysis error (${res.statusCode}): ${res.body}');
      return null;
    } catch (e) {
      debugPrint('Analysis exception: $e');
      return null;
    }
  }

  /// One-step Scan & Analyze.
  Future<ProductAnalysis?> scanAndAnalyze(
    XFile imageFile, {
    String? productHint,
    String? category,
    String provider = 'gemini',
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/scan-and-analyze');
      final request = http.MultipartRequest('POST', uri)
        ..files.add(await _buildImageMultipartFile(imageFile))
        ..fields['provider'] = provider;

      if (productHint != null && productHint.isNotEmpty) {
        request.fields['product_name'] = productHint;
      }
      if (category != null && category.isNotEmpty) {
        request.fields['category'] = category;
      }
      if (_auth.token != null) {
        request.headers['Authorization'] = 'Bearer ${_auth.token}';
      }

      final streamed = await request.send().timeout(_aiTimeout);
      final res = await http.Response.fromStream(streamed).timeout(_aiTimeout);
      final data = _tryDecodeMap(res.body);

      if (res.statusCode == 200 && data != null) {
        return await _finalizeScanResult(ProductAnalysis.fromJson(data));
      }
      if (res.statusCode == 422) {
        throw ScanRetakeException(
          message: data?['error']?.toString() ??
              'Image quality too low for reliable OCR',
          qualityIssues:
              List<String>.from(data?['quality_issues'] as List? ?? const []),
          suggestions:
              List<String>.from(data?['suggestions'] as List? ?? const []),
          confidence: (data?['confidence'] as num?)?.toDouble() ?? 0.0,
        );
      }
      throw Exception(
        data?['error']?.toString() ?? 'Scan failed (status ${res.statusCode})',
      );
    } on ScanRetakeException {
      rethrow;
    } catch (e) {
      debugPrint('Scan and analyze error: $e');
      rethrow;
    }
  }

  /// Fetch user's scan history (coalesces concurrent calls across tabs).
  Future<List<ScanHistoryItem>> getScanHistory({
    bool throwOnServerError = false,
  }) {
    final active = _inFlightHistory;
    if (active != null) return active;

    final future = _fetchScanHistory(throwOnServerError: throwOnServerError)
        .whenComplete(() => _inFlightHistory = null);
    _inFlightHistory = future;
    return future;
  }

  Future<List<ScanHistoryItem>> _fetchScanHistory({
    required bool throwOnServerError,
  }) async {
    if (_auth.token != null) {
      try {
        final uri = Uri.parse('$baseUrl/api/history');
        final res = await http
            .get(uri, headers: _headers())
            .timeout(_standardTimeout);
        if (res.statusCode == 200) {
          final data = _tryDecodeMap(res.body);
          final rawHistory = data?['history'] as List? ?? const [];
          return rawHistory
              .whereType<Map<String, dynamic>>()
              .map(ScanHistoryItem.fromJson)
              .toList();
        }
        if (res.statusCode == 401) {
          await _auth.logout();
          if (throwOnServerError) {
            throw Exception('Session expired. Please sign in again.');
          }
          return const [];
        }
        if (throwOnServerError) {
          throw Exception('Could not load history (status ${res.statusCode}).');
        }
      } catch (e) {
        debugPrint('Get history error: $e');
        if (throwOnServerError) rethrow;
      }
    }
    return _getLocalScans();
  }

  Future<int?> _recordLocalScan(ProductAnalysis a) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localHistoryKey);
      final List<dynamic> list =
          raw != null ? (jsonDecode(raw) as List<dynamic>) : <dynamic>[];
      final assignedId = a.scanId ?? -DateTime.now().microsecondsSinceEpoch;

      final entry = <String, dynamic>{
        'id': assignedId,
        'product_name': a.productName,
        'category': a.category,
        'risk_score': a.displayScore,
        'confidence': a.confidence,
        'flagged_count': a.flagged.length,
        'fssai_number': a.fssaiNumber,
        'is_favorite': a.isFavorite,
        'created_at': DateTime.now().toIso8601String(),
        'is_fallback': a.isFallback,
        'fallback_note': a.fallbackNote,
        'flagged': a.flagged
            .map((f) => {
                  'canonical': f.canonical,
                  'risk_level': f.riskLevel,
                  'health_effects': f.healthEffects,
                  'raw_token': f.rawToken,
                })
            .toList(),
        'clean': a.clean
            .map((c) => {
                  'canonical': c.canonical,
                  'health_effects': c.healthEffects,
                  'raw_token': c.rawToken,
                })
            .toList(),
        'unknown': a.unknown,
      };

      list.insert(0, entry);
      if (list.length > 50) {
        list.removeRange(50, list.length);
      }
      await prefs.setString(_localHistoryKey, jsonEncode(list));
      return assignedId;
    } catch (e) {
      debugPrint('Record local scan error: $e');
      return null;
    }
  }

  Future<List<ScanHistoryItem>> _getLocalScans() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localHistoryKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ScanHistoryItem.fromJson)
          .toList();
    } catch (e) {
      debugPrint('Get local scans error: $e');
      return const [];
    }
  }

  /// Toggle bookmark for a scan (persists to server for signed-in scans, local storage otherwise).
  Future<bool?> toggleFavorite(int scanId) async {
    if (_auth.token != null && scanId > 0) {
      try {
        final uri = Uri.parse('$baseUrl/api/favorites/$scanId');
        final res = await http
            .post(uri, headers: _headers())
            .timeout(_standardTimeout);
        if (res.statusCode == 200) {
          final data = _tryDecodeMap(res.body);
          final isFav = data?['is_favorite'] as bool?;
          if (isFav != null) {
            unawaited(
              _auth.updateLocalCounts(favoriteDelta: isFav ? 1 : -1),
            );
          }
          historyVersion.value++;
          return isFav;
        }
        if (res.statusCode == 401) {
          await _auth.logout();
        }
        return null;
      } catch (e) {
        debugPrint('Toggle favorite error: $e');
        return null;
      }
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localHistoryKey);
      if (raw == null || raw.isEmpty) return null;
      final list = jsonDecode(raw);
      if (list is! List) return null;
      for (final item in list) {
        if (item is Map<String, dynamic> && item['id'] == scanId) {
          final next = !(item['is_favorite'] == true || item['is_favorite'] == 1);
          item['is_favorite'] = next;
          await prefs.setString(_localHistoryKey, jsonEncode(list));
          historyVersion.value++;
          return next;
        }
      }
    } catch (e) {
      debugPrint('Local toggle favorite error: $e');
    }
    return null;
  }

  /// Get category risk profiles for unbranded product fallback.
  Future<List<Map<String, dynamic>>> getCategoryRiskProfiles() async {
    try {
      final uri = Uri.parse('$baseUrl/api/categories/risk-profiles');
      final res = await http.get(uri).timeout(_standardTimeout);
      if (res.statusCode == 200) {
        final data = _tryDecodeMap(res.body);
        final list = data?['profiles'] as List? ?? const [];
        return list.whereType<Map<String, dynamic>>().toList();
      }
      return const [];
    } catch (e) {
      debugPrint('getCategoryRiskProfiles error: $e');
      return const [];
    }
  }

  /// Gemini AI ingredient safety and nutritional analysis.
  Future<GeminiProductAnalysis?> analyzeProduct({
    required List<String> ingredients,
    Map<String, dynamic>? nutritionData,
    String? productName,
  }) async {
    final trimmedName = productName?.trim() ?? '';
    if (ingredients.isEmpty && trimmedName.isEmpty) return null;
    try {
      final uri = Uri.parse('$baseUrl/api/analyze-product');
      final body = <String, dynamic>{
        'ingredients': ingredients.isNotEmpty ? ingredients : [trimmedName],
        'nutrition_data': nutritionData,
      };
      if (trimmedName.isNotEmpty) {
        body['product_name'] = trimmedName;
      }
      final res = await http
          .post(uri, headers: _headers(), body: jsonEncode(body))
          .timeout(_aiTimeout);
      if (res.statusCode == 200) {
        final data = _tryDecodeMap(res.body);
        if (data == null || data['status'] == 'error') return null;
        return GeminiProductAnalysis.fromJson(data);
      }
      debugPrint('analyzeProduct HTTP error: ${res.statusCode} ${res.body}');
      return null;
    } catch (e) {
      debugPrint('analyzeProduct exception: $e');
      return null;
    }
  }

  /// Generate intelligent, Gemini AI-powered healthier food alternatives and swaps.
  Future<AiAlternativesResult?> getAiAlternatives({
    required String productName,
    String? category,
    List<String>? ingredients,
    int? currentScore,
    List<String>? flaggedIngredients,
  }) async {
    try {
      final uri = Uri.parse('$baseUrl/api/ai-alternatives');
      final body = <String, dynamic>{
        'product_name': productName,
        if (category != null && category.isNotEmpty) 'category': category,
        if (ingredients != null && ingredients.isNotEmpty)
          'ingredients': ingredients,
        if (currentScore != null) 'current_score': currentScore,
        if (flaggedIngredients != null && flaggedIngredients.isNotEmpty)
          'flagged_ingredients': flaggedIngredients,
      };

      final res = await http
          .post(uri, headers: _headers(), body: jsonEncode(body))
          .timeout(_aiTimeout);

      if (res.statusCode == 200) {
        final data = _tryDecodeMap(res.body);
        if (data == null || data['status'] == 'error') return null;
        return AiAlternativesResult.fromJson(data);
      }
      debugPrint('getAiAlternatives HTTP error: ${res.statusCode} ${res.body}');
      return null;
    } catch (e) {
      debugPrint('getAiAlternatives exception: $e');
      return null;
    }
  }

  List<FssaiIngredientEntry>? _cachedIngredients;

  /// Scans raw JPEG/PNG bytes (e.g. from live browser WebRTC camera capture).
  Future<ProductAnalysis?> scanBytesAndAnalyze(
    Uint8List bytes, {
    String filename = 'camera_capture.jpg',
  }) {
    final file = XFile.fromData(
      bytes,
      name: filename,
      mimeType: 'image/jpeg',
    );
    return scanAndAnalyze(file);
  }

  /// Instant Open Food Facts lookup by barcode or product name, followed by full FSSAI classification.
  Future<ProductAnalysis?> lookupOpenFoodFacts({
    String? barcode,
    String? productName,
  }) async {
    final cleanBarcode = barcode?.trim() ?? '';
    final cleanName = productName?.trim() ?? '';
    if (cleanBarcode.isEmpty && cleanName.isEmpty) return null;

    try {
      final uri = Uri.parse('$baseUrl/api/off/lookup');
      final res = await http
          .post(
            uri,
            headers: _headers(),
            body: jsonEncode({
              if (cleanBarcode.isNotEmpty) 'barcode': cleanBarcode,
              if (cleanName.isNotEmpty) 'product_name': cleanName,
            }),
          )
          .timeout(_standardTimeout);

      if (res.statusCode != 200) return null;
      final data = _tryDecodeMap(res.body);
      if (data == null || data['found'] != true) return null;

      final offData = OffData.fromJson(data);
      final resolvedName = (offData.offProductName?.trim().isNotEmpty == true)
          ? offData.offProductName!.trim()
          : (cleanName.isNotEmpty ? cleanName : 'Barcode $cleanBarcode');

      final rawIngText = offData.ingredientsText ?? '';
      final parsedIngredients = rawIngText
          .split(RegExp(r'[,;\n]'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      return await analyze(
        productName: resolvedName,
        ingredients: parsedIngredients.isNotEmpty
            ? parsedIngredients
            : [resolvedName],
      );
    } catch (e) {
      debugPrint('lookupOpenFoodFacts error: $e');
      return null;
    }
  }

  /// Fetches the FSSAI ingredient & additive compendium (`/api/ingredients`).
  Future<List<FssaiIngredientEntry>> getIngredientsCompendium({
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        _cachedIngredients != null &&
        _cachedIngredients!.isNotEmpty) {
      return _cachedIngredients!;
    }
    final uri = Uri.parse('$baseUrl/api/ingredients');
    final res = await http.get(uri, headers: _headers()).timeout(_standardTimeout);
    if (res.statusCode == 200) {
      final data = _tryDecodeMap(res.body);
      final raw = data?['ingredients'] as List? ?? const [];
      final parsed = raw
          .whereType<Map<String, dynamic>>()
          .map(FssaiIngredientEntry.fromJson)
          .where((e) => e.canonicalName.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) {
        _cachedIngredients = parsed;
      }
      return parsed;
    }
    throw StateError('Failed to fetch FSSAI ingredients (HTTP ${res.statusCode})');
  }
}
