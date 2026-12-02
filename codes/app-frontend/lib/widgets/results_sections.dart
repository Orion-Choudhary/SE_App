import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../screens/fssai_glossary_screen.dart';
import '../services/dietary_watchlist_service.dart';
import '../theme/app_theme.dart';
import 'willow_controls.dart';
import 'willow_motion.dart';
import 'willow_progress.dart';
import 'willow_ui.dart';

/// Top animated radial score ring + explanation banner on [ResultsScreen].
class ResultsScoreBanner extends StatelessWidget {
  final ProductAnalysis analysis;
  final int score;
  final String? geminiHealthRecommendation;

  const ResultsScoreBanner({
    super.key,
    required this.analysis,
    required this.score,
    this.geminiHealthRecommendation,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final explanation =
        analysis.offData?.aiInsight ??
        geminiHealthRecommendation ??
        (score >= 75
            ? 'Clean profile with minimal risk additives.'
            : (score >= 60
                ? 'Moderate processing; balanced nutrient ratio.'
                : 'High risk ingredients or sugars detected in label.'));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: p.scoreColor(score),
        borderRadius: BorderRadius.circular(24),
        boxShadow: p.cardShadow,
      ),
      child: Row(
        children: [
          WillowScoreRing(
            score: score,
            size: 88,
            strokeWidth: 5.5,
            bottomCaption: 'WILLOW SCORE',
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      analysis.scoreLabel.isNotEmpty
                          ? analysis.scoreLabel
                          : AppTheme.scoreLabel(score),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '${analysis.confidence}% conf.',
                        style: AppTheme.tabularStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  explanation,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Alert banner rendered when the product triggers active user dietary watchlist rules.
class ResultsWatchlistBanner extends StatelessWidget {
  final ProductAnalysis analysis;

  const ResultsWatchlistBanner({super.key, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final service = DietaryWatchlistService();
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final matches = service.evaluateProduct(analysis);
        if (matches.isEmpty) return const SizedBox.shrink();
        final p = AppTheme.palette(context);

        return Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.scoreTerracottaSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: p.scoreTerracotta.withValues(alpha: 0.35),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.health_and_safety_rounded,
                      size: 18,
                      color: p.scoreTerracotta,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Personal Watchlist Alert (${matches.length})',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: p.scoreTerracotta,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final m in matches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${m.rule.label}: detected ${m.matchedTokens.join(', ')}',
                      style: TextStyle(
                        fontSize: 12,
                        color: p.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// FSSAI license signal and optional category-estimate notice.
class ResultsFssaiBanner extends StatelessWidget {
  final ProductAnalysis analysis;

  const ResultsFssaiBanner({super.key, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final hasFssai =
        analysis.fssaiNumber != null && analysis.fssaiNumber!.isNotEmpty;

    return WillowCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      borderRadius: 16,
      boxShadow: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                hasFssai
                    ? Icons.verified_user_rounded
                    : Icons.gpp_maybe_outlined,
                size: 16,
                color: hasFssai ? p.brandGreen : p.scoreAmber,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hasFssai
                      ? 'FSSAI License Detected: ${analysis.fssaiNumber}'
                      : 'No 14-digit FSSAI license number detected on label',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: hasFssai ? p.brandGreen : p.scoreAmber,
                  ),
                ),
              ),
            ],
          ),
          if (analysis.isFallback &&
              (analysis.fallbackNote ?? '').isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.container,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: p.scoreAmber,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Estimated, not exact: ${analysis.fallbackNote}',
                      style: TextStyle(
                        fontSize: 11,
                        color: p.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Nutrition summary card with 21st.dev `Meter`-style progress indicators per nutrient.
class ResultsNutritionCard extends StatelessWidget {
  final ProductAnalysis analysis;
  final GeminiMacronutrients? macros;

  const ResultsNutritionCard({
    super.key,
    required this.analysis,
    this.macros,
  });

  static const _sugarKeys = [
    'sugar', 'glucose', 'fructose', 'sucrose', 'syrup',
    'dextrose', 'maltodextrin', 'jaggery', 'honey', 'caramel',
  ];
  static const _highSatFatKeys = [
    'palm oil', 'palmolein', 'vanaspati', 'hydrogenated', 'shortening', 'lard',
  ];
  static const _modSatFatKeys = [
    'butter', 'ghee', 'coconut oil', 'milk fat', 'cream', 'cocoa butter',
  ];
  static const _fibreRichKeys = [
    'whole wheat', 'whole grain', 'oats', 'millet', 'ragi', 'jowar',
    'bajra', 'bran', 'flax', 'chia', 'lentil', 'chickpea', 'besan',
    'fibre', 'fiber', 'almond', 'walnut', 'seed', 'vegetable', 'fruit',
  ];
  static const _refinedKeys = ['maida', 'refined wheat', 'refined flour'];
  static const _highSaltKeys = ['excess sodium', 'msg', 'monosodium glutamate'];
  static const _modSaltKeys = ['salt', 'sodium', 'brine', 'soy sauce'];

  static double? _labelNum(Map<String, dynamic>? map, String key) {
    if (map == null) return null;
    final v = map[key];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  bool _hasNumericNutrition() {
    final n = analysis.offData?.nutrients;
    final l = analysis.nutritionData;
    return n?.energyKcal != null ||
        n?.sugarsG != null ||
        n?.saturatedFatG != null ||
        n?.fiberG != null ||
        n?.saltG != null ||
        _labelNum(l, 'calories_kcal') != null ||
        _labelNum(l, 'total_sugar_g') != null ||
        _labelNum(l, 'saturated_fat_g') != null ||
        _labelNum(l, 'dietary_fibre_g') != null ||
        _labelNum(l, 'total_fat_g') != null ||
        _labelNum(l, 'sodium_mg') != null ||
        macros?.caloriesKcal != null ||
        macros?.totalSugarG != null ||
        macros?.saturatedFatG != null ||
        macros?.dietaryFibreG != null;
  }

  static bool _hasAny(List<String> source, List<String> keywords) =>
      source.any((item) => keywords.any((k) => item.contains(k)));

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final off = analysis.offData;
    final n = off?.nutrients;
    final l = analysis.nutritionData;
    final energyKcal =
        n?.energyKcal ?? _labelNum(l, 'calories_kcal') ?? macros?.caloriesKcal;
    final sugarsG =
        n?.sugarsG ?? _labelNum(l, 'total_sugar_g') ?? macros?.totalSugarG;
    final satFatG = n?.saturatedFatG ??
        _labelNum(l, 'saturated_fat_g') ??
        macros?.saturatedFatG;
    final fibreG =
        n?.fiberG ?? _labelNum(l, 'dietary_fibre_g') ?? macros?.dietaryFibreG;
    final labelSodiumMg = _labelNum(l, 'sodium_mg');
    final saltG = n?.saltG ??
        (labelSodiumMg != null ? (labelSodiumMg * 2.5) / 1000.0 : null);
    final proteinG =
        n?.proteinsG ?? _labelNum(l, 'protein_g') ?? macros?.proteinG ?? 0.0;
    final carbsG = n?.carbohydratesG ??
        _labelNum(l, 'carbohydrates_g') ??
        macros?.carbohydratesG ??
        0.0;
    final totalFatG =
        n?.fatG ?? _labelNum(l, 'total_fat_g') ?? macros?.totalFatG ?? 0.0;
    final macroFibreG = fibreG ?? 0.0;
    final macroTotal = proteinG + carbsG + totalFatG + macroFibreG;

    final validGrade = const {'a', 'b', 'c', 'd', 'e'}
            .contains(off?.nutriscoreGrade?.toLowerCase())
        ? off!.nutriscoreGrade!.toUpperCase()
        : null;
    final validNova =
        (off?.novaGroup != null && off!.novaGroup! >= 1 && off.novaGroup! <= 4)
            ? off.novaGroup
            : null;
    final healthBenefit = (off?.healthBenefit ?? '').trim();
    final bestTime = (off?.bestTimeToEat ?? '').trim();

    final flaggedLower =
        analysis.flagged.map((f) => f.canonical.toLowerCase()).toList();
    final allIngredientsLower =
        analysis.allIngredients.map((s) => s.toLowerCase()).toList()
          ..addAll(flaggedLower)
          ..addAll(analysis.clean.map((c) => c.canonical.toLowerCase()));

    final hasFlaggedSugar = _hasAny(flaggedLower, _sugarKeys);
    final hasAnySugar = _hasAny(allIngredientsLower, _sugarKeys);
    final hasHighSatFat = _hasAny(allIngredientsLower, _highSatFatKeys);
    final hasModSatFat = _hasAny(allIngredientsLower, _modSatFatKeys);
    final hasFibreRich = _hasAny(allIngredientsLower, _fibreRichKeys);
    final hasRefined = _hasAny(allIngredientsLower, _refinedKeys);
    final hasFlaggedSalt = _hasAny(flaggedLower, _highSaltKeys);
    final hasModSalt = _hasAny(allIngredientsLower, _modSaltKeys);

    return WillowCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Nutrition at a glance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _hasNumericNutrition() ? 'Per 100 g' : 'From ingredients',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.brandGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Energy',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  energyKcal != null
                      ? '${energyKcal.toInt()} kcal'
                      : (analysis.offData != null
                          ? 'Not listed'
                          : 'Ingredient-based'),
                  style: AppTheme.tabularStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Divider(color: p.border, height: 1),
          const SizedBox(height: 8),
          _buildNumericOrKeywordRow(
            p: p,
            name: 'Sugars',
            grams: sugarsG,
            highThreshold: 15.0,
            modThreshold: 5.0,
            fallbackAmount: () => hasFlaggedSugar
                ? 'Present'
                : (hasAnySugar ? 'Listed' : 'None listed'),
            fallbackBadge: () => hasFlaggedSugar
                ? 'High'
                : (hasAnySugar ? 'Moderate' : 'Low'),
            fallbackColor: () => hasFlaggedSugar
                ? p.scoreTerracotta
                : (hasAnySugar ? p.scoreAmber : p.scoreGreen),
            fallbackRatio: () => hasFlaggedSugar ? 0.88 : (hasAnySugar ? 0.52 : 0.16),
          ),
          _buildNumericOrKeywordRow(
            p: p,
            name: 'Saturated fat',
            grams: satFatG,
            highThreshold: 5.0,
            modThreshold: 1.5,
            fallbackAmount: () => hasHighSatFat
                ? 'Palm / trans base'
                : (hasModSatFat ? 'Dairy / oil base' : 'None listed'),
            fallbackBadge: () => hasHighSatFat
                ? 'High'
                : (hasModSatFat ? 'Moderate' : 'Low'),
            fallbackColor: () => hasHighSatFat
                ? p.scoreTerracotta
                : (hasModSatFat ? p.scoreAmber : p.scoreGreen),
            fallbackRatio: () => hasHighSatFat ? 0.88 : (hasModSatFat ? 0.52 : 0.16),
          ),
          _buildNumericOrKeywordRow(
            p: p,
            name: 'Fibre',
            grams: fibreG,
            highThreshold: 3.0,
            modThreshold: 0.5,
            higherIsBetter: true,
            fallbackAmount: () => hasFibreRich
                ? 'Whole-food source'
                : (hasRefined ? 'Refined base' : 'Minimal'),
            fallbackBadge: () =>
                hasFibreRich ? 'Good' : (hasRefined ? 'Low' : 'Moderate'),
            fallbackColor: () => hasFibreRich
                ? p.scoreGreen
                : (hasRefined ? p.scoreTerracotta : p.scoreAmber),
            fallbackRatio: () => hasFibreRich ? 0.85 : (hasRefined ? 0.18 : 0.45),
          ),
          _buildNumericOrKeywordRow(
            p: p,
            name: 'Salt',
            grams: saltG,
            highThreshold: 1.5,
            modThreshold: 0.3,
            decimals: 2,
            fallbackAmount: () => hasFlaggedSalt
                ? 'Present'
                : (hasModSalt ? 'Added' : 'None listed'),
            fallbackBadge: () => hasFlaggedSalt
                ? 'High'
                : (hasModSalt ? 'Moderate' : 'Low'),
            fallbackColor: () => hasFlaggedSalt
                ? p.scoreTerracotta
                : (hasModSalt ? p.scoreAmber : p.scoreGreen),
            fallbackRatio: () => hasFlaggedSalt ? 0.85 : (hasModSalt ? 0.48 : 0.16),
          ),
          if (validGrade != null || validNova != null) ...[
            const SizedBox(height: 14),
            Divider(color: p.border, height: 1),
            const SizedBox(height: 14),
            _buildGradeAndNovaStrip(
              p: p,
              nutriscoreGrade: validGrade,
              novaGroup: validNova,
            ),
          ],
          if (macroTotal > 0.1) ...[
            const SizedBox(height: 14),
            Divider(color: p.border, height: 1),
            const SizedBox(height: 14),
            Text(
              'Macronutrient Balance (per 100 g)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            WillowSegmentedMeter(
              thickness: 10,
              segments: [
                if (proteinG > 0)
                  WillowMeterSegment(
                    label: 'Protein',
                    valueText: '${proteinG.toStringAsFixed(1)} g',
                    share: proteinG / macroTotal,
                    color: p.brandGreen,
                  ),
                if (carbsG > 0)
                  WillowMeterSegment(
                    label: 'Carbohydrates',
                    valueText: '${carbsG.toStringAsFixed(1)} g',
                    share: carbsG / macroTotal,
                    color: p.scoreAmber,
                  ),
                if (totalFatG > 0)
                  WillowMeterSegment(
                    label: 'Total Fat',
                    valueText: '${totalFatG.toStringAsFixed(1)} g',
                    share: totalFatG / macroTotal,
                    color: p.scoreTerracotta,
                  ),
                if (macroFibreG > 0)
                  WillowMeterSegment(
                    label: 'Dietary Fibre',
                    valueText: '${macroFibreG.toStringAsFixed(1)} g',
                    share: macroFibreG / macroTotal,
                    color: p.actionGreen.withValues(alpha: 0.72),
                  ),
              ],
            ),
          ],
          if (healthBenefit.isNotEmpty || bestTime.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (healthBenefit.isNotEmpty)
                  WillowStatusPill(
                    label: healthBenefit,
                    icon: Icons.spa_outlined,
                    backgroundColor: p.pillLight,
                    foregroundColor: p.pillText,
                  ),
                if (bestTime.isNotEmpty)
                  WillowStatusPill(
                    label: bestTime,
                    icon: Icons.schedule_rounded,
                    backgroundColor: p.container,
                    foregroundColor: p.textPrimary,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGradeAndNovaStrip({
    required WillowPalette p,
    required String? nutriscoreGrade,
    required int? novaGroup,
  }) {
    const grades = ['A', 'B', 'C', 'D', 'E'];
    Color gradeColor(String letter) => switch (letter) {
          'A' || 'B' => p.scoreGreen,
          'C' => p.scoreAmber,
          _ => p.scoreTerracotta,
        };
    String novaLabel(int g) => switch (g) {
          1 => 'NOVA 1 · Unprocessed',
          2 => 'NOVA 2 · Culinary',
          3 => 'NOVA 3 · Processed',
          _ => 'NOVA 4 · Ultra-processed',
        };
    Color novaColor(int g) => switch (g) {
          1 || 2 => p.scoreGreen,
          3 => p.scoreAmber,
          _ => p.scoreTerracotta,
        };

    return Wrap(
      spacing: 12,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        if (nutriscoreGrade != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Nutri-Score',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              for (final letter in grades) ...[
                Container(
                  width: letter == nutriscoreGrade ? 26 : 20,
                  height: letter == nutriscoreGrade ? 26 : 22,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 3),
                  decoration: BoxDecoration(
                    color: letter == nutriscoreGrade
                        ? gradeColor(letter)
                        : gradeColor(letter).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: letter == nutriscoreGrade ? 12 : 10,
                      fontWeight: FontWeight.w800,
                      color: letter == nutriscoreGrade
                          ? Colors.white
                          : gradeColor(letter),
                    ),
                  ),
                ),
              ],
            ],
          ),
        if (novaGroup != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: novaColor(novaGroup).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(100),
              border: Border.all(
                color: novaColor(novaGroup).withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              novaLabel(novaGroup),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: novaColor(novaGroup),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildNumericOrKeywordRow({
    required WillowPalette p,
    required String name,
    required double? grams,
    required double highThreshold,
    required double modThreshold,
    bool higherIsBetter = false,
    int decimals = 1,
    required String Function() fallbackAmount,
    required String Function() fallbackBadge,
    required Color Function() fallbackColor,
    required double Function() fallbackRatio,
  }) {
    final String amount;
    final String badge;
    final Color color;
    final double ratio;

    if (grams != null) {
      amount = '${grams.toStringAsFixed(decimals)} g';
      ratio = (grams / (highThreshold * 1.35)).clamp(0.08, 1.0);
      if (higherIsBetter) {
        if (grams >= highThreshold) {
          badge = 'Good';
          color = p.scoreGreen;
        } else if (grams > modThreshold) {
          badge = 'Moderate';
          color = p.scoreAmber;
        } else {
          badge = 'Low';
          color = p.scoreTerracotta;
        }
      } else {
        if (grams > highThreshold) {
          badge = 'High';
          color = p.scoreTerracotta;
        } else if (grams > modThreshold) {
          badge = 'Moderate';
          color = p.scoreAmber;
        } else {
          badge = 'Low';
          color = p.scoreGreen;
        }
      }
    } else {
      amount = fallbackAmount();
      badge = fallbackBadge();
      color = fallbackColor();
      ratio = fallbackRatio();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 24,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 150),
                child: Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: AppTheme.tabularStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: WillowMetricMeter(ratio: ratio, color: color, height: 3.5),
          ),
        ],
      ),
    );
  }
}

/// Breakdown of flagged, clean, and unlisted ingredients.
class ResultsIngredientsCard extends StatelessWidget {
  final ProductAnalysis analysis;

  const ResultsIngredientsCard({super.key, required this.analysis});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final totalIngredients =
        analysis.flagged.length + analysis.clean.length + analysis.unknown.length;
    final hasFlagged = analysis.flagged.isNotEmpty;

    return WillowCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Inside the ingredients',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$totalIngredients ingredients',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.brandGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (hasFlagged) ...[
            Text(
              'Flagged Additives & Sugars:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.scoreTerracotta,
              ),
            ),
            const SizedBox(height: 6),
            ...analysis.flagged.map(
              (f) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            FssaiGlossaryScreen(initialQuery: f.canonical),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '• ',
                          style: TextStyle(color: p.scoreTerracotta),
                        ),
                        Expanded(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${f.canonical}: ',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: p.textPrimary,
                                  ),
                                ),
                                TextSpan(
                                  text: f.healthEffects,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.open_in_new_rounded,
                          size: 13,
                          color: p.brandGreen,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (analysis.clean.isNotEmpty) ...[
            Text(
              'Clean Ingredients Detected:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.brandGreen,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              analysis.clean.map((c) => c.canonical).join(', '),
              style: TextStyle(
                fontSize: 13,
                color: p.textPrimary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (analysis.unknown.isNotEmpty) ...[
            Text(
              'Other Listed Ingredients:',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: p.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              analysis.unknown.join(', '),
              style: TextStyle(
                fontSize: 12.5,
                color: p.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: p.container,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: hasFlagged ? p.scoreAmber : p.scoreGreen,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    hasFlagged
                        ? Icons.info_outline_rounded
                        : Icons.check_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    hasFlagged
                        ? '${analysis.flagged.length} additives or refined sugars detected. Ingredients are listed from most to least by weight.'
                        : 'Clean ingredient formulation. Minimal or zero synthetic additives detected.',
                    style: TextStyle(
                      fontSize: 12,
                      color: hasFlagged ? p.scoreAmber : p.scoreGreen,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => FssaiGlossaryScreen(
                      initialQuery: hasFlagged
                          ? analysis.flagged.first.canonical
                          : null,
                    ),
                  ),
                );
              },
              icon: Icon(
                Icons.menu_book_rounded,
                size: 15,
                color: p.brandGreen,
              ),
              label: Text(
                'Browse FSSAI Compendium',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.brandGreen,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gemini AI safety analysis section featuring 21st.dev `ThinkingTool` shimmer,
/// `SkeletonSwap` placeholders, and `ProximityAccordion` harmful ingredient cards.
class ResultsGeminiSection extends StatelessWidget {
  final bool isLoading;
  final bool hasError;
  final GeminiProductAnalysis? analysis;
  final VoidCallback onRetry;

  const ResultsGeminiSection({
    super.key,
    required this.isLoading,
    required this.hasError,
    required this.analysis,
    required this.onRetry,
  });

  static ({Color fg, Color bg}) _riskColors(String level, WillowPalette p) {
    switch (level.toLowerCase()) {
      case 'high':
        return (fg: p.scoreTerracotta, bg: p.scoreTerracottaSoft);
      case 'moderate':
        return (fg: p.scoreAmber, bg: p.container);
      default:
        return (fg: p.scoreGreen, bg: p.pillLight);
    }
  }

  static ({Color fg, Color bg}) _ratingColors(String rating, WillowPalette p) {
    switch (rating.toLowerCase()) {
      case 'good':
        return (fg: p.scoreGreen, bg: p.pillLight);
      case 'poor':
        return (fg: p.scoreTerracotta, bg: p.scoreTerracottaSoft);
      default:
        return (fg: p.scoreAmber, bg: p.container);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    if (isLoading) {
      return const WillowCard(
        borderRadius: 20,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AiSectionHeader(
              trailing: WillowStatusPill(
                label: 'Analyzing',
                pulse: true,
              ),
            ),
            SizedBox(height: 12),
            WillowThinkingShimmer(
              label: 'Cross-checking FSSAI rules & nutritional profile…',
              isThinking: true,
            ),
            SizedBox(height: 14),
            WillowSkeletonGroup(lines: 3),
          ],
        ),
      );
    }

    if (hasError || analysis == null) {
      return WillowErrorCard(
        message: 'AI analysis unavailable. Showing FSSAI ingredient data only.',
        onRetry: onRetry,
      );
    }

    final g = analysis!;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: AppTheme.easeOutQuint,
      child: Column(
        key: const ValueKey('gemini-ready'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WillowCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _AiSectionHeader(
                  trailing: WillowStatusPill(
                    label: g.isAiPowered ? 'Gemini AI' : 'Local Fallback',
                    icon: g.isAiPowered
                        ? Icons.auto_awesome_rounded
                        : Icons.shield_outlined,
                    pulse: g.isAiPowered,
                    backgroundColor: g.isAiPowered ? p.pillLight : p.container,
                    foregroundColor:
                        g.isAiPowered ? p.pillText : p.textMuted,
                  ),
                ),
                if (g.ingredientSummary.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  WillowThinkingShimmer(
                    label: g.isAiPowered
                        ? 'AI formulation synthesis complete'
                        : 'Deterministic safety synthesis ready',
                    isThinking: false,
                    reasoningText: g.ingredientSummary,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    g.ingredientSummary,
                    style: TextStyle(
                      fontSize: 13,
                      color: p.textMuted,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (g.harmfulIngredients.isNotEmpty)
            ...g.harmfulIngredients
                .map((hi) => _buildHarmfulIngredientCard(hi, p))
          else
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.pillLight,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: p.brandGreen.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    color: p.brandGreen,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'No significant harmful ingredients identified by AI analysis.',
                      style: TextStyle(
                        fontSize: 13,
                        color: p.pillText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          _buildNutritionalAssessmentCard(g.nutritionalAssessment, p),
        ],
      ),
    );
  }

  Widget _buildHarmfulIngredientCard(
    GeminiHarmfulIngredient hi,
    WillowPalette p,
  ) {
    final risk = _riskColors(hi.riskLevel, p);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: WillowAccordionCard(
        borderColor: risk.fg.withValues(alpha: 0.35),
        leading: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: risk.bg,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            Icons.warning_amber_rounded,
            color: risk.fg,
            size: 18,
          ),
        ),
        title: Text(
          hi.name,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        subtitle: Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: risk.bg,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                '${hi.riskLevel} Risk',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: risk.fg,
                ),
              ),
            ),
            if (hi.category.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: p.container,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  hi.category,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: p.textMuted,
                  ),
                ),
              ),
          ],
        ),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hi.explanation.isNotEmpty) ...[
              Text(
                hi.explanation,
                style: TextStyle(
                  fontSize: 13,
                  color: p.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (hi.potentialConcerns.isNotEmpty) ...[
              Text(
                'Potential Concerns:',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              ...hi.potentialConcerns.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: risk.fg)),
                      Expanded(
                        child: Text(
                          c,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textMuted,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (hi.precautions.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.container,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      color: p.scoreAmber,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        hi.precautions,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
            ],
            if (hi.doseDependency)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    Icon(
                      Icons.scale_rounded,
                      size: 13,
                      color: p.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        'Concern is dose-dependent',
                        style: TextStyle(
                          fontSize: 11,
                          color: p.textMuted,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionalAssessmentCard(
    GeminiNutritionalAssessment na,
    WillowPalette p,
  ) {
    final rating = _ratingColors(na.overallRating, p);
    return WillowCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Nutritional Assessment',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: rating.bg,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  na.overallRating,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: rating.fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (na.proteinAssessment.isNotEmpty)
            _buildAssessmentRow(
              Icons.fitness_center_rounded,
              'Protein',
              na.proteinAssessment,
              p,
            ),
          if (na.sugarAssessment.isNotEmpty)
            _buildAssessmentRow(
              Icons.local_cafe_rounded,
              'Sugar',
              na.sugarAssessment,
              p,
            ),
          if (na.fatAssessment.isNotEmpty)
            _buildAssessmentRow(
              Icons.opacity_rounded,
              'Fat',
              na.fatAssessment,
              p,
            ),
          if (na.overallSummary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Divider(color: p.border),
            const SizedBox(height: 8),
            Text(
              na.overallSummary,
              style: TextStyle(
                fontSize: 13,
                color: p.textMuted,
                height: 1.5,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAssessmentRow(
    IconData icon,
    String label,
    String text,
    WillowPalette p,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: p.brandGreen),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textPrimary,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12,
                color: p.textMuted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AiSectionHeader extends StatelessWidget {
  final Widget? trailing;

  const _AiSectionHeader({this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.container,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            Icons.auto_awesome_rounded,
            color: p.brandGreen,
            size: 15,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'AI Safety Analysis',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Interactive "What-If" Reformulation Simulator using exact `classifier.py`
/// penalty weights (High Risk: -20 pts, Watch: -9 pts, Clean: +2 up to +10, base 85).
class ResultsWhatIfSimulatorCard extends StatefulWidget {
  final ProductAnalysis analysis;

  const ResultsWhatIfSimulatorCard({super.key, required this.analysis});

  @override
  State<ResultsWhatIfSimulatorCard> createState() =>
      _ResultsWhatIfSimulatorCardState();
}

class _ResultsWhatIfSimulatorCardState
    extends State<ResultsWhatIfSimulatorCard> {
  final Set<String> _removedCanonicals = <String>{};

  int _computeSimulatedScore() {
    final remaining = widget.analysis.flagged
        .where((f) => !_removedCanonicals.contains(f.canonical));
    int highPenalty = 0;
    int watchPenalty = 0;
    for (final f in remaining) {
      if (f.riskLevel == 'high') {
        highPenalty += 20;
      } else {
        watchPenalty += 9;
      }
    }
    final cleanBonus = (widget.analysis.clean.length * 2).clamp(0, 10);
    final raw = 85 - (highPenalty + watchPenalty) + cleanBonus;
    return raw.clamp(5, 100);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.analysis.flagged.isEmpty) return const SizedBox.shrink();
    final p = AppTheme.palette(context);
    final baseScore = widget.analysis.riskScore;
    final simulated = _removedCanonicals.isEmpty
        ? baseScore
        : _computeSimulatedScore();
    final delta = simulated - baseScore;
    final simColor = p.scoreColor(simulated);

    return WillowCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.pillLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 18,
                  color: p.brandGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'What-If Score Simulator',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Tap flagged additives to simulate removing them',
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    ),
                  ],
                ),
              ),
              if (_removedCanonicals.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _removedCanonicals.clear()),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 30),
                  ),
                  child: Text(
                    'Reset',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.brandGreen,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: p.container,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Text(
                  'Simulated Score',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
                const Spacer(),
                WillowAnimatedCounter(
                  value: simulated,
                  suffix: ' / 100',
                  style: AppTheme.tabularStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: simColor,
                  ),
                ),
                if (delta > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.pillLight,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '+$delta pts',
                      style: AppTheme.tabularStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: p.scoreGreen,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.analysis.flagged.map((f) {
              final removed = _removedCanonicals.contains(f.canonical);
              final isHigh = f.riskLevel == 'high';
              final pts = isHigh ? 20 : 9;
              final accent = isHigh ? p.scoreTerracotta : p.scoreAmber;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (removed) {
                      _removedCanonicals.remove(f.canonical);
                    } else {
                      _removedCanonicals.add(f.canonical);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: removed
                        ? p.pillLight
                        : accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(
                      color: removed
                          ? p.brandGreen.withValues(alpha: 0.4)
                          : accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        removed
                            ? Icons.check_circle_rounded
                            : Icons.remove_circle_outline_rounded,
                        size: 14,
                        color: removed ? p.brandGreen : accent,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        f.canonical,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          decoration:
                              removed ? TextDecoration.lineThrough : null,
                          color: removed ? p.textMuted : p.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        removed ? '+$pts' : '-$pts',
                        style: AppTheme.tabularStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: removed ? p.scoreGreen : accent,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

/// Opens the adaptive sheet explaining how Willow computes product safety scores,
/// visualized with 21st.dev `Progress.segments` interactive weight breakdown.
void showScoreMethodologySheet(BuildContext context, ProductAnalysis analysis) {
  final p = AppTheme.palette(context);
  final hasOff = analysis.offData != null;

  showWillowAdaptiveSheet<void>(
    context: context,
    builder: (ctx) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'How this score is built',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: p.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                color: p.textPrimary,
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          const SizedBox(height: 14),
          WillowSegmentedMeter(
            segments: [
              WillowMeterSegment(
                label: 'FSSAI Ingredient Safety',
                detail: hasOff ? '60% weight' : '100% weight',
                valueText: '${analysis.riskScore}/100',
                share: hasOff ? 0.60 : 1.0,
                color: p.brandGreen,
              ),
              WillowMeterSegment(
                label: 'Nutri-Score Grade',
                detail: analysis.offData?.nutriscoreGrade != null
                    ? '30% weight'
                    : 'Not available',
                valueText:
                    analysis.offData?.nutriscoreGrade?.toUpperCase() ?? 'N/A',
                share: hasOff ? 0.30 : 0.0,
                color: p.scoreAmber,
              ),
              WillowMeterSegment(
                label: 'NOVA Processing Group',
                detail: analysis.offData?.novaGroup != null
                    ? '10% weight'
                    : 'Not available',
                valueText: analysis.offData?.novaGroup != null
                    ? 'Group ${analysis.offData!.novaGroup}'
                    : 'N/A',
                share: hasOff ? 0.10 : 0.0,
                color: p.scoreTerracotta,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Tap or hover any factor above to isolate its contribution. Willow evaluates raw additives, banned emulsifiers, sugars, and nutritional density deterministically using official FSSAI standards.',
            style: TextStyle(
              fontSize: 12,
              color: p.textMuted,
              height: 1.5,
            ),
          ),
        ],
      );
    },
  );
}
