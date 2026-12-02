import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_progress.dart';
import '../widgets/willow_ui.dart';

/// Side-by-side Head-to-Head Product Comparison screen.
class CompareProductsScreen extends StatelessWidget {
  final ProductAnalysis productA;
  final ProductAnalysis productB;

  const CompareProductsScreen({
    super.key,
    required this.productA,
    required this.productB,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final scoreA = productA.displayScore;
    final scoreB = productB.displayScore;
    final diff = (scoreA - scoreB).abs();

    final String winnerHeadline;
    final Color winnerColor;
    if (scoreA > scoreB) {
      winnerHeadline = '${productA.productName} wins by +$diff pts';
      winnerColor = p.scoreGreen;
    } else if (scoreB > scoreA) {
      winnerHeadline = '${productB.productName} wins by +$diff pts';
      winnerColor = p.scoreGreen;
    } else {
      winnerHeadline = 'Tie — both products score $scoreA / 100';
      winnerColor = p.scoreAmber;
    }

    final highA =
        productA.flagged.where((f) => f.riskLevel == 'high').length;
    final highB =
        productB.flagged.where((f) => f.riskLevel == 'high').length;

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
                  vertical: 10,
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
                      child: Text(
                        'Head-to-Head Compare',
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
                    const SizedBox(width: 46),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Winner Banner
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: winnerColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: winnerColor.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.emoji_events_rounded,
                              color: winnerColor,
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                winnerHeadline,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Side-by-side Score Rings
                      Row(
                        children: [
                          Expanded(
                            child: _buildProductHeaderCard(
                              productA,
                              isWinner: scoreA > scoreB,
                              p: p,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildProductHeaderCard(
                              productB,
                              isWinner: scoreB > scoreA,
                              p: p,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Metric Comparison Table
                      WillowCard(
                        padding: const EdgeInsets.all(16),
                        borderRadius: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Safety Breakdown',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: p.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _buildCompareRow(
                              label: 'Willow Score',
                              valA: '$scoreA / 100',
                              valB: '$scoreB / 100',
                              aBetter: scoreA > scoreB,
                              bBetter: scoreB > scoreA,
                              p: p,
                            ),
                            _buildCompareRow(
                              label: 'High-Risk Additives',
                              valA: '$highA',
                              valB: '$highB',
                              aBetter: highA < highB,
                              bBetter: highB < highA,
                              p: p,
                            ),
                            _buildCompareRow(
                              label: 'Total Flagged',
                              valA: '${productA.flagged.length}',
                              valB: '${productB.flagged.length}',
                              aBetter: productA.flagged.length <
                                  productB.flagged.length,
                              bBetter: productB.flagged.length <
                                  productA.flagged.length,
                              p: p,
                            ),
                            _buildCompareRow(
                              label: 'Clean Ingredients',
                              valA: '${productA.clean.length}',
                              valB: '${productB.clean.length}',
                              aBetter: productA.clean.length >
                                  productB.clean.length,
                              bBetter: productB.clean.length >
                                  productA.clean.length,
                              p: p,
                            ),
                            _buildCompareRow(
                              label: 'FSSAI License',
                              valA: (productA.fssaiNumber ?? '').isNotEmpty
                                  ? 'Detected'
                                  : 'Not listed',
                              valB: (productB.fssaiNumber ?? '').isNotEmpty
                                  ? 'Detected'
                                  : 'Not listed',
                              aBetter: (productA.fssaiNumber ?? '').isNotEmpty &&
                                  (productB.fssaiNumber ?? '').isEmpty,
                              bBetter: (productB.fssaiNumber ?? '').isNotEmpty &&
                                  (productA.fssaiNumber ?? '').isEmpty,
                              p: p,
                            ),
                            _buildCompareRow(
                              label: 'OCR Confidence',
                              valA: '${productA.confidence}%',
                              valB: '${productB.confidence}%',
                              aBetter: false,
                              bBetter: false,
                              p: p,
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Flagged Additives Side-by-Side
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: _buildFlaggedColumn(productA, p),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildFlaggedColumn(productB, p),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const WillowFooterNotice(),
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

  Widget _buildProductHeaderCard(
    ProductAnalysis item, {
    required bool isWinner,
    required WillowPalette p,
  }) {
    return WillowCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 20,
      borderColor:
          isWinner ? p.scoreGreen.withValues(alpha: 0.55) : p.border,
      child: Column(
        children: [
          if (isWinner)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: p.pillLight,
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                'BETTER CHOICE',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: p.brandGreen,
                ),
              ),
            )
          else
            const SizedBox(height: 24),
          WillowScoreRing(
            score: item.displayScore,
            size: 74,
            strokeWidth: 7,
          ),
          const SizedBox(height: 10),
          Text(
            item.productName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: p.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _buildCompareRow({
    required String label,
    required String valA,
    required String valB,
    required bool aBetter,
    required bool bBetter,
    required WillowPalette p,
    bool isLast = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: p.border, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              valA,
              textAlign: TextAlign.left,
              style: AppTheme.tabularStyle(
                fontSize: 12.5,
                fontWeight: aBetter ? FontWeight.w800 : FontWeight.w600,
                color: aBetter ? p.scoreGreen : p.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: p.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valB,
              textAlign: TextAlign.right,
              style: AppTheme.tabularStyle(
                fontSize: 12.5,
                fontWeight: bBetter ? FontWeight.w800 : FontWeight.w600,
                color: bBetter ? p.scoreGreen : p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlaggedColumn(ProductAnalysis item, WillowPalette p) {
    return WillowCard(
      padding: const EdgeInsets.all(12),
      borderRadius: 16,
      boxShadow: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Flagged in ${item.productName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          if (item.flagged.isEmpty)
            Text(
              'None detected',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: p.scoreGreen,
              ),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: item.flagged.map((f) {
                final isHigh = f.riskLevel == 'high';
                final fg = isHigh ? p.scoreTerracotta : p.scoreAmber;
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    f.canonical,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: fg,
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
