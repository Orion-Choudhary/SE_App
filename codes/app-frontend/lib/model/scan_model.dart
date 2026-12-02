/// Models for Willow Food Safety Scanner — includes Open Food Facts enrichment fields.
library scan_model;

int _asInt(dynamic v, [int fallback = 0]) {
  if (v is int) return v;
  if (v is num) return v.round();
  if (v == null) return fallback;
  final parsed = double.tryParse(v.toString());
  return parsed?.round() ?? fallback;
}

int? _asIntOrNull(dynamic v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.round();
  return double.tryParse(v.toString())?.round();
}

double? _asDoubleOrNull(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}

List<String> _asStringList(dynamic v) {
  if (v is! List) return const [];
  return v.map((e) => e.toString()).toList();
}

Map<String, dynamic> _asMap(dynamic v) {
  return v is Map<String, dynamic> ? v : const {};
}

// ─────────────────────────────────────────────────────────────────────────────
// Gemini AI Analysis Models
// ─────────────────────────────────────────────────────────────────────────────

/// A single ingredient flagged by Gemini with its risk assessment.
class GeminiHarmfulIngredient {
  final String name;
  final String category;
  final String riskLevel; // 'Low', 'Moderate', 'High'
  final List<String> potentialConcerns;
  final String explanation;
  final bool doseDependency;
  final String precautions;

  GeminiHarmfulIngredient({
    required this.name,
    required this.category,
    required this.riskLevel,
    required this.potentialConcerns,
    required this.explanation,
    required this.doseDependency,
    required this.precautions,
  });

  factory GeminiHarmfulIngredient.fromJson(Map<String, dynamic> json) {
    return GeminiHarmfulIngredient(
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      riskLevel: json['risk_level']?.toString() ?? 'Low',
      potentialConcerns: _asStringList(json['potential_concerns']),
      explanation: json['explanation']?.toString() ?? '',
      doseDependency: json['dose_dependency'] == true,
      precautions: json['precautions']?.toString() ?? '',
    );
  }
}

/// Macronutrient data returned by Gemini (values are null when no label available).
class GeminiMacronutrients {
  final double? caloriesKcal;
  final double? carbohydratesG;
  final double? proteinG;
  final double? totalFatG;
  final double? saturatedFatG;
  final double? transFatG;
  final double? dietaryFibreG;
  final double? totalSugarG;
  final double? addedSugarG;
  final String dataSource; // 'nutrition_label' | 'not_available'

  GeminiMacronutrients({
    this.caloriesKcal,
    this.carbohydratesG,
    this.proteinG,
    this.totalFatG,
    this.saturatedFatG,
    this.transFatG,
    this.dietaryFibreG,
    this.totalSugarG,
    this.addedSugarG,
    required this.dataSource,
  });

  bool get hasData =>
      caloriesKcal != null || totalFatG != null || proteinG != null;

  factory GeminiMacronutrients.fromJson(Map<String, dynamic> json) {
    return GeminiMacronutrients(
      caloriesKcal: _asDoubleOrNull(json['calories_kcal']),
      carbohydratesG: _asDoubleOrNull(json['carbohydrates_g']),
      proteinG: _asDoubleOrNull(json['protein_g']),
      totalFatG: _asDoubleOrNull(json['total_fat_g']),
      saturatedFatG: _asDoubleOrNull(json['saturated_fat_g']),
      transFatG: _asDoubleOrNull(json['trans_fat_g']),
      dietaryFibreG: _asDoubleOrNull(json['dietary_fibre_g']),
      totalSugarG: _asDoubleOrNull(json['total_sugar_g']),
      addedSugarG: _asDoubleOrNull(json['added_sugar_g']),
      dataSource: json['data_source']?.toString() ?? 'not_available',
    );
  }
}

/// Holistic nutritional assessment from Gemini.
class GeminiNutritionalAssessment {
  final String overallRating; // 'Good', 'Moderate', 'Poor', 'Unrated'
  final String proteinAssessment;
  final String sugarAssessment;
  final String fatAssessment;
  final String overallSummary;

  GeminiNutritionalAssessment({
    required this.overallRating,
    required this.proteinAssessment,
    required this.sugarAssessment,
    required this.fatAssessment,
    required this.overallSummary,
  });

  factory GeminiNutritionalAssessment.fromJson(Map<String, dynamic> json) {
    return GeminiNutritionalAssessment(
      overallRating: json['overall_rating']?.toString() ?? 'Unrated',
      proteinAssessment: json['protein_assessment']?.toString() ?? '',
      sugarAssessment: json['sugar_assessment']?.toString() ?? '',
      fatAssessment: json['fat_assessment']?.toString() ?? '',
      overallSummary: json['overall_summary']?.toString() ?? '',
    );
  }
}

/// Full Gemini AI product analysis wrapping all sub-models.
class GeminiProductAnalysis {
  final String status; // 'success' | 'fallback' | 'error'
  final List<GeminiHarmfulIngredient> harmfulIngredients;
  final GeminiMacronutrients macronutrients;
  final GeminiNutritionalAssessment nutritionalAssessment;
  final String ingredientSummary;
  final String healthRecommendation;
  final List<AlternativeSwap> healthyAlternatives;

  GeminiProductAnalysis({
    required this.status,
    required this.harmfulIngredients,
    required this.macronutrients,
    required this.nutritionalAssessment,
    required this.ingredientSummary,
    required this.healthRecommendation,
    this.healthyAlternatives = const [],
  });

  bool get isAiPowered => status == 'success';

  factory GeminiProductAnalysis.fromJson(Map<String, dynamic> json) {
    final pa = _asMap(json['product_analysis']);
    final hiList = (pa['harmful_ingredients'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(GeminiHarmfulIngredient.fromJson)
        .toList();
    final macroJson = _asMap(pa['macronutrients']);
    final assessJson = _asMap(pa['nutritional_assessment']);
    final alts = (pa['healthy_alternatives'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AlternativeSwap.fromJson)
        .toList();

    return GeminiProductAnalysis(
      status: json['status']?.toString() ?? 'fallback',
      harmfulIngredients: hiList,
      macronutrients: GeminiMacronutrients.fromJson(macroJson),
      nutritionalAssessment: GeminiNutritionalAssessment.fromJson(assessJson),
      ingredientSummary: pa['ingredient_summary']?.toString() ?? '',
      healthRecommendation: pa['health_recommendation']?.toString() ?? '',
      healthyAlternatives: alts,
    );
  }
}

class FlaggedIngredient {
  final String canonical;
  final String riskLevel; // 'high' or 'watch'
  final String healthEffects;
  final String? fssaiRef;
  final String rawToken;

  FlaggedIngredient({
    required this.canonical,
    required this.riskLevel,
    required this.healthEffects,
    this.fssaiRef,
    required this.rawToken,
  });

  factory FlaggedIngredient.fromJson(Map<String, dynamic> json) {
    return FlaggedIngredient(
      canonical: json['canonical']?.toString() ?? '',
      riskLevel: json['risk_level']?.toString() ?? 'watch',
      healthEffects: json['health_effects']?.toString() ?? '',
      fssaiRef: json['fssai_ref']?.toString(),
      rawToken: json['raw_token']?.toString() ?? json['canonical']?.toString() ?? '',
    );
  }
}

class CleanIngredient {
  final String canonical;
  final String healthEffects;
  final String rawToken;

  CleanIngredient({
    required this.canonical,
    required this.healthEffects,
    required this.rawToken,
  });

  factory CleanIngredient.fromJson(Map<String, dynamic> json) {
    return CleanIngredient(
      canonical: json['canonical']?.toString() ?? '',
      healthEffects: json['health_effects']?.toString() ?? '',
      rawToken: json['raw_token']?.toString() ?? json['canonical']?.toString() ?? '',
    );
  }
}

class AlternativeSwap {
  final String name;
  final int score;
  final String price;
  final String? note;

  // Rich Gemini AI-powered fields
  final String? brand;
  final String? whyHealthier;
  final List<String> avoidedIngredients;
  final List<String> keyBenefits;
  final String? swapType; // 'Packaged Brand', 'Whole Food Alternative', 'Clean Label'
  final String priceBand; // 'Budget', 'Mid', 'Premium'

  AlternativeSwap({
    required this.name,
    required this.score,
    required this.price,
    this.note,
    this.brand,
    this.whyHealthier,
    this.avoidedIngredients = const [],
    this.keyBenefits = const [],
    this.swapType,
    this.priceBand = 'Mid',
  });

  factory AlternativeSwap.fromJson(Map<String, dynamic> json) {
    final priceStr = (json['price'] ?? '').toString();
    final rawBand = (json['price_band'] ?? '').toString().trim();
    String resolvedBand = rawBand;
    if (resolvedBand.isEmpty) {
      final lower = priceStr.toLowerCase();
      final numMatch = RegExp(r'(\d+)').firstMatch(priceStr);
      final numericPrice = numMatch != null ? int.tryParse(numMatch.group(1)!) : null;
      if (lower.contains('budget') || (numericPrice != null && numericPrice <= 60)) {
        resolvedBand = 'Budget';
      } else if (lower.contains('premium') ||
          lower.contains('higher') ||
          (numericPrice != null && numericPrice >= 150)) {
        resolvedBand = 'Premium';
      } else {
        resolvedBand = 'Mid';
      }
    }
    return AlternativeSwap(
      name: json['name']?.toString() ?? '',
      score: _asInt(json['score'], 75),
      price: priceStr,
      note: json['note']?.toString(),
      brand: json['brand']?.toString(),
      whyHealthier: json['why_healthier']?.toString() ?? json['note']?.toString(),
      avoidedIngredients: _asStringList(json['avoided_ingredients']),
      keyBenefits: _asStringList(json['key_benefits']),
      swapType: json['swap_type']?.toString(),
      priceBand: resolvedBand,
    );
  }
}

class ScanRetakeException implements Exception {
  final String message;
  final List<String> qualityIssues;
  final List<String> suggestions;
  final double confidence;

  ScanRetakeException({
    required this.message,
    this.qualityIssues = const [],
    this.suggestions = const [],
    this.confidence = 0.0,
  });

  @override
  String toString() => message;
}

class AiAlternativesResult {
  final String status;
  final String productName;
  final String category;
  final int? currentScore;
  final String summary;
  final List<AlternativeSwap> alternatives;
  final List<String> groceryTips;

  AiAlternativesResult({
    required this.status,
    required this.productName,
    required this.category,
    this.currentScore,
    required this.summary,
    required this.alternatives,
    required this.groceryTips,
  });

  bool get isAiPowered => status == 'success';

  factory AiAlternativesResult.fromJson(Map<String, dynamic> json) {
    final rawAlts = json['alternatives'] as List? ?? const [];
    return AiAlternativesResult(
      status: json['status']?.toString() ?? 'fallback',
      productName: json['product_name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      currentScore: _asIntOrNull(json['current_score']),
      summary: json['summary']?.toString() ?? '',
      alternatives: rawAlts
          .whereType<Map<String, dynamic>>()
          .map(AlternativeSwap.fromJson)
          .toList(),
      groceryTips: _asStringList(json['grocery_tips']),
    );
  }
}

/// Nutriment data from Open Food Facts (per 100g)
class OffNutrients {
  final double? energyKcal;
  final double? fatG;
  final double? saturatedFatG;
  final double? carbohydratesG;
  final double? sugarsG;
  final double? fiberG;
  final double? proteinsG;
  final double? saltG;

  OffNutrients({
    this.energyKcal,
    this.fatG,
    this.saturatedFatG,
    this.carbohydratesG,
    this.sugarsG,
    this.fiberG,
    this.proteinsG,
    this.saltG,
  });

  factory OffNutrients.fromJson(Map<String, dynamic> json) {
    return OffNutrients(
      energyKcal: _asDoubleOrNull(json['energy_kcal']),
      fatG: _asDoubleOrNull(json['fat_g']),
      saturatedFatG: _asDoubleOrNull(json['saturated_fat_g']),
      carbohydratesG: _asDoubleOrNull(json['carbohydrates_g']),
      sugarsG: _asDoubleOrNull(json['sugars_g']),
      fiberG: _asDoubleOrNull(json['fiber_g']),
      proteinsG: _asDoubleOrNull(json['proteins_g']),
      saltG: _asDoubleOrNull(json['salt_g']),
    );
  }
}

/// Open Food Facts enrichment data attached to a ProductAnalysis
class OffData {
  final String? offProductName;
  final String? offBrands;
  final String? offImageUrl;
  final String? nutriscoreGrade; // 'a' to 'e'
  final int? nutriscoreScore;    // 10-90
  final int? novaGroup;          // 1-4
  final List<String> additives;
  final String? aiInsight;
  final String? healthBenefit;
  final String? bestTimeToEat;
  final OffNutrients? nutrients;
  final String? ingredientsText;

  OffData({
    this.offProductName,
    this.offBrands,
    this.offImageUrl,
    this.nutriscoreGrade,
    this.nutriscoreScore,
    this.novaGroup,
    required this.additives,
    this.aiInsight,
    this.healthBenefit,
    this.bestTimeToEat,
    this.nutrients,
    this.ingredientsText,
  });

  factory OffData.fromJson(Map<String, dynamic> json) {
    final tags = _asMap(json['health_tags']);
    final nutrJson = json['nutrients'];

    return OffData(
      offProductName: json['off_product_name']?.toString(),
      offBrands: json['off_brands']?.toString(),
      offImageUrl: json['off_image_url']?.toString(),
      nutriscoreGrade: json['nutriscore_grade']?.toString(),
      nutriscoreScore: _asIntOrNull(json['nutriscore_score']),
      novaGroup: _asIntOrNull(json['nova_group']),
      additives: _asStringList(json['additives']),
      aiInsight: json['ai_insight']?.toString(),
      healthBenefit: tags['health_benefit']?.toString(),
      bestTimeToEat: tags['best_time_to_eat']?.toString(),
      nutrients: nutrJson is Map<String, dynamic>
          ? OffNutrients.fromJson(nutrJson)
          : null,
      ingredientsText: json['ingredients_text']?.toString(),
    );
  }
}

class ProductAnalysis {
  final String productName;
  final String category;
  final int riskScore;
  final String scoreLabel;
  final int confidence;
  final bool isFallback;
  final String? fallbackNote;
  final String? fssaiNumber;
  final List<FlaggedIngredient> flagged;
  final List<CleanIngredient> clean;
  final List<String> unknown;
  final List<AlternativeSwap> alternatives;
  final int? scanId;
  final bool isFavorite;
  final String? rawText;
  final String? provider;
  final String? imageUri;

  // Open Food Facts enrichment
  final OffData? offData;
  final int? blendedScore;
  // Vision-OCR extracted nutrition table per 100g/100ml (when printed on label)
  final Map<String, dynamic>? nutritionData;

  ProductAnalysis({
    required this.productName,
    required this.category,
    required this.riskScore,
    required this.scoreLabel,
    required this.confidence,
    required this.isFallback,
    this.fallbackNote,
    this.fssaiNumber,
    required this.flagged,
    required this.clean,
    required this.unknown,
    required this.alternatives,
    this.scanId,
    this.isFavorite = false,
    this.rawText,
    this.provider,
    this.imageUri,
    this.offData,
    this.blendedScore,
    this.nutritionData,
  });

  /// The best available health score (blended if OFF data present, else local)
  int get displayScore => blendedScore ?? riskScore;

  /// Flattened ingredient tokens across flagged, clean, and unknown lists.
  List<String> get allIngredients => [
        ...flagged.map((f) => f.rawToken.isNotEmpty ? f.rawToken : f.canonical),
        ...clean.map((c) => c.rawToken.isNotEmpty ? c.rawToken : c.canonical),
        ...unknown,
      ].where((s) => s.isNotEmpty).toList();

  ProductAnalysis copyWith({
    int? scanId,
    bool? isFavorite,
  }) {
    return ProductAnalysis(
      productName: productName,
      category: category,
      riskScore: riskScore,
      scoreLabel: scoreLabel,
      confidence: confidence,
      isFallback: isFallback,
      fallbackNote: fallbackNote,
      fssaiNumber: fssaiNumber,
      flagged: flagged,
      clean: clean,
      unknown: unknown,
      alternatives: alternatives,
      scanId: scanId ?? this.scanId,
      isFavorite: isFavorite ?? this.isFavorite,
      rawText: rawText,
      provider: provider,
      imageUri: imageUri,
      offData: offData,
      blendedScore: blendedScore,
      nutritionData: nutritionData,
    );
  }

  /// Reconstructs a [ProductAnalysis] from a saved [ScanHistoryItem] for opening ResultsScreen.
  factory ProductAnalysis.fromHistoryItem(ScanHistoryItem item) {
    final label = item.riskScore >= 75
        ? 'Great choice'
        : item.riskScore >= 50
            ? 'Moderate choice'
            : 'Room to improve';
    return ProductAnalysis(
      productName: item.productName,
      category: item.category,
      riskScore: item.riskScore,
      scoreLabel: label,
      confidence: item.confidence,
      isFallback: item.isFallback,
      fallbackNote: item.fallbackNote,
      fssaiNumber: item.fssaiNumber,
      flagged: item.flagged,
      clean: item.clean,
      unknown: item.unknown,
      alternatives: const [],
      scanId: item.id,
      isFavorite: item.isFavorite,
    );
  }

  factory ProductAnalysis.fromJson(Map<String, dynamic> json) {
    final flaggedList = (json['flagged'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(FlaggedIngredient.fromJson)
        .toList();

    final cleanList = (json['clean'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(CleanIngredient.fromJson)
        .toList();

    final altList = (json['alternatives'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(AlternativeSwap.fromJson)
        .toList();

    final unknownList = _asStringList(json['unknown']);
    final offJson = json['off_data'];

    return ProductAnalysis(
      productName: json['product_name']?.toString() ?? 'Packaged Food',
      category: json['category']?.toString() ?? 'Namkeen / Fried Snacks',
      riskScore: _asInt(json['risk_score'], 50),
      scoreLabel: json['score_label']?.toString() ?? 'Moderate',
      confidence: _asInt(json['confidence'], 50),
      isFallback: json['is_fallback'] == true || json['is_fallback'] == 1,
      fallbackNote: json['fallback_note']?.toString(),
      fssaiNumber: json['fssai_number']?.toString(),
      flagged: flaggedList,
      clean: cleanList,
      unknown: unknownList,
      alternatives: altList,
      scanId: _asIntOrNull(json['scan_id']),
      isFavorite: json['is_favorite'] == true || json['is_favorite'] == 1,
      rawText: json['raw_text']?.toString(),
      provider: json['provider']?.toString(),
      imageUri: json['image_uri']?.toString(),
      offData: offJson is Map<String, dynamic> ? OffData.fromJson(offJson) : null,
      blendedScore: _asIntOrNull(json['blended_score']),
      nutritionData: json['nutrition_data'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['nutrition_data'] as Map)
          : null,
    );
  }
}

class ScanHistoryItem {
  final int id;
  final String productName;
  final String category;
  final int riskScore;
  final int confidence;
  final int flaggedCount;
  final String? fssaiNumber;
  final bool isFavorite;
  final String createdAt;
  final bool isFallback;
  final String? fallbackNote;
  final List<FlaggedIngredient> flagged;
  final List<CleanIngredient> clean;
  final List<String> unknown;

  ScanHistoryItem({
    required this.id,
    required this.productName,
    required this.category,
    required this.riskScore,
    required this.confidence,
    required this.flaggedCount,
    this.fssaiNumber,
    required this.isFavorite,
    required this.createdAt,
    this.isFallback = false,
    this.fallbackNote,
    this.flagged = const [],
    this.clean = const [],
    this.unknown = const [],
  });

  DateTime? get parsedCreatedAt {
    if (createdAt.isEmpty) return null;
    try {
      // SQLite CURRENT_TIMESTAMP produces "YYYY-MM-DD HH:MM:SS" in UTC without timezone info.
      final hasTz = createdAt.endsWith('Z') ||
          RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(createdAt);
      if (!hasTz && RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}').hasMatch(createdAt)) {
        return DateTime.parse('${createdAt.replaceFirst(' ', 'T')}Z').toLocal();
      }
      return DateTime.parse(createdAt).toLocal();
    } catch (_) {
      return null;
    }
  }

  String get timeAgo {
    final dt = parsedCreatedAt;
    if (dt == null) return createdAt.isEmpty ? 'Recent' : createdAt;
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes <= 0 ? 1 : diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  factory ScanHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawFlagged = json['flagged'] as List? ?? const [];
    final flaggedList = rawFlagged
        .map((f) => f is Map<String, dynamic>
            ? FlaggedIngredient.fromJson(f)
            : FlaggedIngredient(
                canonical: f.toString(),
                riskLevel: 'watch',
                healthEffects: '',
                rawToken: f.toString(),
              ))
        .toList();

    final rawClean = json['clean'] as List? ?? const [];
    final cleanList = rawClean
        .map((c) => c is Map<String, dynamic>
            ? CleanIngredient.fromJson(c)
            : CleanIngredient(
                canonical: c.toString(),
                healthEffects: '',
                rawToken: c.toString(),
              ))
        .toList();

    final rawUnknown = _asStringList(json['unknown']);

    return ScanHistoryItem(
      id: _asInt(json['id']),
      productName: json['product_name']?.toString() ?? 'Product',
      category: json['category']?.toString() ?? 'General Food',
      riskScore: _asInt(json['risk_score'], 50),
      confidence: _asInt(json['confidence'], 50),
      flaggedCount: _asInt(json['flagged_count'], flaggedList.length),
      fssaiNumber: json['fssai_number']?.toString(),
      isFavorite: json['is_favorite'] == true || json['is_favorite'] == 1,
      createdAt: json['created_at']?.toString() ?? '',
      isFallback: json['is_fallback'] == true || json['is_fallback'] == 1,
      fallbackNote: json['fallback_note']?.toString(),
      flagged: flaggedList,
      clean: cleanList,
      unknown: rawUnknown,
    );
  }
}

/// Entry from the FSSAI ingredient & additive database (`/api/ingredients`).
class FssaiIngredientEntry {
  final int id;
  final String canonicalName;
  final String category;
  final String riskLevel;
  final String healthEffects;
  final String fssaiRef;

  const FssaiIngredientEntry({
    required this.id,
    required this.canonicalName,
    required this.category,
    required this.riskLevel,
    required this.healthEffects,
    required this.fssaiRef,
  });

  factory FssaiIngredientEntry.fromJson(Map<String, dynamic> json) {
    return FssaiIngredientEntry(
      id: _asInt(json['id']),
      canonicalName: json['canonical_name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      riskLevel: json['risk_level']?.toString() ?? 'watch',
      healthEffects: json['health_effects']?.toString() ?? '',
      fssaiRef: json['fssai_ref']?.toString() ?? '',
    );
  }
}
