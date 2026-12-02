import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/results_sections.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_ui.dart';
import 'alternatives_screen.dart';
import 'compare_products_screen.dart';

class ResultsScreen extends StatefulWidget {
  final ProductAnalysis analysis;
  final Uint8List? imageBytes;

  const ResultsScreen({
    super.key,
    required this.analysis,
    this.imageBytes,
  });

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final _scanner = IngredientScannerService();
  late bool _isFavorite;
  bool _isTogglingFavorite = false;

  GeminiProductAnalysis? _geminiAnalysis;
  bool _geminiLoading = true;
  bool _geminiError = false;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.analysis.isFavorite;
    _loadGeminiAnalysis();
  }

  Future<void> _loadGeminiAnalysis() async {
    final a = widget.analysis;
    final ingredients = a.allIngredients;
    final trimmedName = a.productName.trim();

    if (ingredients.isEmpty && trimmedName.isEmpty) {
      if (mounted) {
        setState(() {
          _geminiLoading = false;
          _geminiError = true;
        });
      }
      return;
    }

    if (mounted && (!_geminiLoading || _geminiError)) {
      setState(() {
        _geminiLoading = true;
        _geminiError = false;
      });
    }

    try {
      final result = await _scanner.analyzeProduct(
        ingredients: ingredients.isNotEmpty ? ingredients : [trimmedName],
        nutritionData: a.nutritionData,
        productName: trimmedName,
      );
      if (mounted) {
        setState(() {
          _geminiAnalysis = result;
          _geminiLoading = false;
          _geminiError = result == null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _geminiLoading = false;
          _geminiError = true;
        });
      }
    }
  }

  Future<void> _openComparePicker(ProductAnalysis current) async {
    final history = await _scanner.getScanHistory();
    if (!mounted) return;
    final candidates = history
        .where((h) =>
            h.id != current.scanId ||
            h.productName.toLowerCase() != current.productName.toLowerCase())
        .toList();
    if (candidates.isEmpty) {
      showWillowToast(
        context,
        'Scan at least one other product first to compare side-by-side.',
        icon: Icons.compare_arrows_rounded,
      );
      return;
    }

    final p = AppTheme.palette(context);
    final chosen = await showWillowAdaptiveSheet<ScanHistoryItem>(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Compare with...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick a scanned product to compare head-to-head against ${current.productName}.',
            style: TextStyle(fontSize: 12, color: p.textMuted),
          ),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: candidates.length,
              separatorBuilder: (_, __) => Divider(color: p.border, height: 1),
              itemBuilder: (_, i) {
                final item = candidates[i];
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    item.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    item.category,
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  ),
                  trailing: WillowScorePill(score: item.riskScore),
                  onTap: () => Navigator.pop(ctx, item),
                );
              },
            ),
          ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CompareProductsScreen(
          productA: current,
          productB: ProductAnalysis.fromHistoryItem(chosen),
        ),
      ),
    );
  }

  Future<void> _toggleFavorite() async {
    if (_isTogglingFavorite) return;
    final scanId = widget.analysis.scanId;
    if (scanId == null) {
      showWillowToast(
        context,
        'This scan cannot be bookmarked yet.',
        isError: true,
      );
      return;
    }
    setState(() => _isTogglingFavorite = true);
    try {
      final res = await _scanner.toggleFavorite(scanId);
      if (!mounted) return;
      if (res != null) {
        setState(() => _isFavorite = res);
        showWillowToast(
          context,
          _isFavorite ? 'Saved to Bookmarks' : 'Removed from Bookmarks',
          icon: _isFavorite
              ? Icons.bookmark_added_rounded
              : Icons.bookmark_remove_outlined,
        );
      } else {
        showWillowToast(
          context,
          'Could not update bookmark. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isTogglingFavorite = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final a = widget.analysis;
    final score = a.displayScore;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: ResponsiveFrame(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    WillowCircleIconButton(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: p.textPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Product rating',
                        textAlign: TextAlign.center,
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
                    WillowCircleIconButton(
                      onTap: _isTogglingFavorite ? null : _toggleFavorite,
                      child: Icon(
                        _isFavorite
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: _isFavorite ? p.brandGreen : p.textPrimary,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Product Hero Banner
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: p.container,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: p.cardShadow,
                        ),
                        child: Stack(
                          children: [
                            Positioned(
                              left: 14,
                              top: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: p.card,
                                  borderRadius: BorderRadius.circular(100),
                                  boxShadow: p.subtleShadow,
                                ),
                                child: Text(
                                  a.isFallback
                                      ? 'CATEGORY ESTIMATE'
                                      : 'SCANNED LABEL',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.5,
                                    color: p.brandGreen,
                                  ),
                                ),
                              ),
                            ),
                            Center(child: _buildHeroMedia(a, p)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Product identity
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${a.category.toUpperCase()} · SCANNED',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.brandGreen,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            a.productName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.4,
                              height: 1.15,
                              color: p.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      ResultsScoreBanner(
                        analysis: a,
                        score: score,
                        geminiHealthRecommendation:
                            _geminiAnalysis?.healthRecommendation,
                      ),
                      ResultsWatchlistBanner(analysis: a),
                      const SizedBox(height: 14),

                      ResultsFssaiBanner(analysis: a),
                      const SizedBox(height: 14),

                      ResultsNutritionCard(
                        analysis: a,
                        macros: _geminiAnalysis?.macronutrients,
                      ),
                      const SizedBox(height: 18),

                      ResultsIngredientsCard(analysis: a),
                      if (a.flagged.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        ResultsWhatIfSimulatorCard(analysis: a),
                      ],
                      const SizedBox(height: 16),

                      ResultsGeminiSection(
                        isLoading: _geminiLoading,
                        hasError: _geminiError,
                        analysis: _geminiAnalysis,
                        onRetry: _loadGeminiAnalysis,
                      ),
                      const SizedBox(height: 16),

                      OutlinedButton.icon(
                        onPressed: () => _openComparePicker(a),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: p.brandGreen,
                          side: BorderSide(
                            color: p.brandGreen.withValues(alpha: 0.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                        label: const Text(
                          'Compare Head-to-Head with Another Scan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => showScoreMethodologySheet(context, a),
                        child: WillowCard(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          borderRadius: 16,
                          child: Row(
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: p.container,
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: Icon(
                                  Icons.bar_chart_rounded,
                                  color: p.brandGreen,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'How this score is built',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: p.textPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: p.brandGreen,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      ElevatedButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AlternativesScreen(
                                originalProduct: a,
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.actionGreen,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 54),
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                'Explore better-rated swaps',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            SizedBox(width: 10),
                            Icon(Icons.eco_rounded, size: 18),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      const WillowFooterNotice(showBrandPromise: false),
                      const SizedBox(height: 20),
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

  Widget _buildHeroMedia(ProductAnalysis a, WillowPalette p) {
    if (widget.imageBytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.memory(
          widget.imageBytes!,
          width: 150,
          height: 176,
          fit: BoxFit.cover,
        ),
      );
    }
    final imageUrl = a.offData?.offImageUrl;
    if (imageUrl != null && imageUrl.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.network(
          imageUrl,
          width: 150,
          height: 176,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(
            Icons.inventory_2_rounded,
            color: p.brandGreen,
            size: 80,
          ),
        ),
      );
    }
    return Icon(
      Icons.inventory_2_rounded,
      color: p.brandGreen,
      size: 80,
    );
  }
}
