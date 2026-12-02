import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_motion.dart';
import '../widgets/willow_ui.dart';

class AlternativesScreen extends StatefulWidget {
  final ProductAnalysis originalProduct;

  const AlternativesScreen({
    super.key,
    required this.originalProduct,
  });

  @override
  State<AlternativesScreen> createState() => _AlternativesScreenState();
}

class _AlternativesScreenState extends State<AlternativesScreen> {
  final _scanner = IngredientScannerService();

  AiAlternativesResult? _aiResult;
  List<AlternativeSwap> _alternatives = [];
  bool _isLoading = true;
  bool _isFetching = false;
  String? _loadError;
  String _selectedFilter = 'All'; // 'All', 'Packaged Brand', 'Whole Food Alternative'
  String _selectedPriceBand = 'All'; // 'All', 'Budget', 'Mid', 'Premium'

  @override
  void initState() {
    super.initState();
    _alternatives = widget.originalProduct.alternatives;
    _loadAiAlternatives();
  }

  Future<void> _loadAiAlternatives() async {
    if (_isFetching) return;
    _isFetching = true;
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }

    final p = widget.originalProduct;
    final ingredients = p.allIngredients;
    final flaggedNames = p.flagged.map((f) => f.canonical).toList();

    try {
      final res = await _scanner.getAiAlternatives(
        productName: p.productName,
        category: p.category,
        ingredients: ingredients,
        currentScore: p.displayScore,
        flaggedIngredients: flaggedNames,
      );

      if (mounted) {
        setState(() {
          _isLoading = false;
          if (res != null && res.alternatives.isNotEmpty) {
            _aiResult = res;
            _alternatives = res.alternatives;
            _loadError = null;
          } else if (_alternatives.isEmpty) {
            _loadError =
                'Could not fetch AI alternatives right now. Tap refresh to retry.';
          }
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (_alternatives.isEmpty) {
            _loadError =
                'Network error while loading alternatives. Tap refresh to retry.';
          }
        });
      }
    } finally {
      _isFetching = false;
    }
  }

  bool _matchesCategoryFilter(AlternativeSwap a, String filter) {
    if (filter == 'All') return true;
    final st = (a.swapType ?? '').toLowerCase();
    if (filter == 'Packaged Brand') {
      final isWhole = st.contains('whole') || st.contains('kitchen');
      if (st.isNotEmpty &&
          isWhole &&
          !(st.contains('packaged') ||
              st.contains('brand') ||
              st.contains('clean'))) {
        return false;
      }
      if (st.isEmpty && (a.brand == null || a.brand!.isEmpty)) {
        return false;
      }
      return true;
    }
    if (filter == 'Whole Food Alternative') {
      return st.contains('whole') ||
          st.contains('food') ||
          st.contains('kitchen');
    }
    return true;
  }

  List<AlternativeSwap> get _filteredAlternatives {
    return _alternatives.where((a) {
      if (!_matchesCategoryFilter(a, _selectedFilter)) return false;
      if (_selectedPriceBand != 'All' &&
          !a.priceBand.toLowerCase().contains(_selectedPriceBand.toLowerCase())) {
        return false;
      }
      return true;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final originalScore = widget.originalProduct.displayScore;
    final displayAlts = _filteredAlternatives;
    final isAiPowered = _aiResult?.isAiPowered == true;
    final packagedCount = _alternatives
        .where((a) => _matchesCategoryFilter(a, 'Packaged Brand'))
        .length;
    final wholeCount = _alternatives
        .where((a) => _matchesCategoryFilter(a, 'Whole Food Alternative'))
        .length;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: ResponsiveFrame(
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    WillowCircleIconButton(
                      onTap: () => Navigator.pop(context),
                      backgroundColor: p.container,
                      boxShadow: null,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        color: p.textPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              'Better-rated swaps',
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
                          WillowStatusPill(
                            label: isAiPowered ? 'Gemini AI' : 'Curated',
                            icon: isAiPowered
                                ? Icons.auto_awesome_rounded
                                : Icons.eco_rounded,
                            pulse: isAiPowered,
                            backgroundColor:
                                isAiPowered ? p.pillLight : p.container,
                            foregroundColor:
                                isAiPowered ? p.pillText : p.brandGreen,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    WillowCircleIconButton(
                      onTap: _isLoading ? null : _loadAiAlternatives,
                      backgroundColor: p.container,
                      boxShadow: null,
                      child: _isLoading
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: p.brandGreen,
                              ),
                            )
                          : Icon(
                              Icons.refresh_rounded,
                              color: p.textPrimary,
                              size: 18,
                            ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'A better choice.',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -0.6,
                                height: 1.15,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _aiResult != null && _aiResult!.summary.isNotEmpty
                                  ? _aiResult!.summary
                                  : 'Healthier alternatives curated to replace harmful additives.',
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textMuted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Highlighted Comparison Bar (#26693)
                            WillowCard(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 18,
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 48,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: p.container,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.inventory_2_outlined,
                                      color: p.brandGreen,
                                      size: 24,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'SWAPPING FROM',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            color: p.textMuted,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          widget.originalProduct.productName,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  WillowScorePill(
                                    score: originalScore,
                                    fontSize: 12,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            // Category Filter Chips with live counts (#22213 / #44978)
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: Row(
                                children: [
                                  WillowFilterChip(
                                    label: 'All Swaps',
                                    count: _alternatives.length,
                                    isSelected: _selectedFilter == 'All',
                                    onTap: () =>
                                        setState(() => _selectedFilter = 'All'),
                                  ),
                                  const SizedBox(width: 8),
                                  WillowFilterChip(
                                    label: 'Packaged Brands',
                                    count: packagedCount,
                                    isSelected:
                                        _selectedFilter == 'Packaged Brand',
                                    onTap: () => setState(
                                      () => _selectedFilter = 'Packaged Brand',
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  WillowFilterChip(
                                    label: 'Whole Foods & Kitchen',
                                    count: wholeCount,
                                    isSelected: _selectedFilter ==
                                        'Whole Food Alternative',
                                    onTap: () => setState(
                                      () => _selectedFilter =
                                          'Whole Food Alternative',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Price Band Filter Chips
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: Row(
                                children: [
                                  for (final item in const [
                                    (value: 'All', label: 'All Prices'),
                                    (value: 'Budget', label: 'Budget'),
                                    (value: 'Mid', label: 'Mid-Range'),
                                    (value: 'Premium', label: 'Premium'),
                                  ]) ...[
                                    WillowFilterChip(
                                      label: item.label,
                                      subtleVariant: true,
                                      isSelected:
                                          _selectedPriceBand == item.value,
                                      onTap: () => setState(
                                        () => _selectedPriceBand = item.value,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),

                            if (_isLoading) ...[
                              const WillowCard(
                                borderRadius: 20,
                                boxShadow: null,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    WillowThinkingShimmer(
                                      label:
                                          'Finding cleaner alternatives with Gemini AI…',
                                      isThinking: true,
                                    ),
                                    SizedBox(height: 12),
                                    WillowSkeletonGroup(lines: 3),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],

                            if (_loadError != null && !_isLoading) ...[
                              WillowErrorCard(
                                message: _loadError!,
                                onRetry: _loadAiAlternatives,
                              ),
                              const SizedBox(height: 16),
                            ],

                            // Results Heading
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${displayAlts.length} healthier options',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: p.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isAiPowered
                                          ? Icons.auto_awesome_rounded
                                          : Icons.verified_outlined,
                                      size: 14,
                                      color: p.brandGreen,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      isAiPowered
                                          ? 'AI Recommended'
                                          : 'Curated Swaps',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: p.brandGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (displayAlts.isEmpty && !_isLoading)
                              _buildEmptyState(originalScore)
                            else
                              ...displayAlts.map((swap) {
                                final ptsDiff = swap.score - originalScore;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _buildAlternativeCard(swap, ptsDiff, p),
                                );
                              }),

                            if (_aiResult != null &&
                                _aiResult!.groceryTips.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              WillowCard(
                                padding: const EdgeInsets.all(16),
                                borderRadius: 18,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 26,
                                          height: 26,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: p.actionGreen,
                                            borderRadius: BorderRadius.circular(
                                              13,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.shopping_bag_outlined,
                                            size: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Smart Grocery Shopping Tips',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: p.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    ..._aiResult!.groceryTips.map(
                                      (tip) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 6,
                                        ),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.lightbulb_outline_rounded,
                                              size: 14,
                                              color: p.brandGreen,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Text(
                                                tip,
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
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 14),
                            Text(
                              'Different foods serve different dietary needs — compare full ingredients and nutritional portions too.',
                              style: TextStyle(
                                fontSize: 11,
                                color: p.textMuted,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const WillowFooterNotice(
                              showMedicalDisclaimer: false,
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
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

  Widget _buildEmptyState(int originalScore) {
    final hasAnyAlternatives = _alternatives.isNotEmpty;
    final showGreatChoice = !hasAnyAlternatives && originalScore >= 75;
    final activeFilterSummary = [
      if (_selectedFilter != 'All') _selectedFilter,
      if (_selectedPriceBand != 'All') '$_selectedPriceBand price',
    ].join(' · ');

    if (showGreatChoice) {
      return WillowSearchEmptyState(
        icon: Icons.check_circle_outline_rounded,
        title: 'Great Choice Already!',
        subtitle:
            'This product already has a high nutritional score ($originalScore/100).',
      );
    }

    return WillowSearchEmptyState(
      icon: Icons.filter_alt_off_rounded,
      title: activeFilterSummary.isNotEmpty
          ? 'No swaps matching "$activeFilterSummary"'
          : 'No Matching Swaps',
      subtitle:
          'Try resetting category or price filters to inspect all recommended options.',
      actionLabel: 'Show All Swaps',
      onAction: () {
        setState(() {
          _selectedFilter = 'All';
          _selectedPriceBand = 'All';
        });
      },
      secondaryLabel: 'Refresh Suggestions',
      onSecondary: _loadAiAlternatives,
    );
  }

  Widget _buildAlternativeCard(
    AlternativeSwap swap,
    int ptsDiff,
    WillowPalette p,
  ) {
    final priceText = swap.price.trim().isNotEmpty
        ? '${swap.price.trim()} · ${swap.priceBand}'
        : swap.priceBand;

    return WillowPressScale(
      borderRadius: BorderRadius.circular(22),
      child: WillowCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 22,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    WillowScorePill(
                      score: swap.score,
                      fontSize: 13,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                    ),
                    if (ptsDiff > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.pillLight,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          '+$ptsDiff pts',
                          style: AppTheme.tabularStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: p.pillText,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (swap.swapType != null && swap.swapType!.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.container,
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      swap.swapType!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: p.textMuted,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.container,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.eco_rounded,
                    color: p.brandGreen,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        swap.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      if (swap.brand != null && swap.brand!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          swap.brand!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: p.brandGreen,
                          ),
                        ),
                      ],
                      const SizedBox(height: 3),
                      Text(
                        priceText,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            if (swap.whyHealthier != null && swap.whyHealthier!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.pillLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      size: 15,
                      color: p.brandGreen,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        swap.whyHealthier!,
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
            ],

            if (swap.avoidedIngredients.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: swap.avoidedIngredients
                    .map(
                      (ing) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.scoreTerracottaSoft,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.block_rounded,
                              size: 10,
                              color: p.scoreTerracotta,
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                'Zero $ing',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: p.scoreTerracotta,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],

            if (swap.keyBenefits.isNotEmpty) ...[
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: swap.keyBenefits
                    .map(
                      (ben) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: p.pillLight,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          '✓ $ben',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: p.pillText,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
