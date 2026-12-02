import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../services/auth_service.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_motion.dart';
import '../widgets/willow_ui.dart';
import 'fssai_glossary_screen.dart';
import 'profile_screen.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onGoToScan;
  final VoidCallback? onGoToHistory;

  const HomeScreen({
    super.key,
    this.onGoToScan,
    this.onGoToHistory,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scanner = IngredientScannerService();
  final _auth = AuthService();
  List<ScanHistoryItem> _recentScans = [];
  bool _isLoading = true;
  bool _isFetching = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadRecentScans();
    _auth.addListener(_onHistoryOrAuthChanged);
    IngredientScannerService.historyVersion.addListener(_onHistoryOrAuthChanged);
  }

  @override
  void dispose() {
    _auth.removeListener(_onHistoryOrAuthChanged);
    IngredientScannerService.historyVersion
        .removeListener(_onHistoryOrAuthChanged);
    super.dispose();
  }

  void _onHistoryOrAuthChanged() {
    if (mounted) _loadRecentScans();
  }

  Future<void> _loadRecentScans() async {
    if (_isFetching) return;
    _isFetching = true;
    try {
      final items = await _scanner.getScanHistory(throwOnServerError: true);
      if (mounted) {
        setState(() {
          _recentScans = items;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Could not load recent scans. Pull down to retry.';
        });
      }
    } finally {
      _isFetching = false;
    }
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }

  String _getUserInitials(String username) {
    final trimmed = username.trim();
    if (trimmed.isEmpty) return 'G';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length > 1) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  void _openScannedItem(ScanHistoryItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ResultsScreen(
          analysis: ProductAnalysis.fromHistoryItem(item),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final user = _auth.currentUser;
    final username = user?.username.trim().isNotEmpty == true
        ? user!.username.trim()
        : 'Guest';
    final initials = _getUserInitials(username);

    final totalScans = _recentScans.length;
    final avgScore = totalScans == 0
        ? 0
        : (_recentScans.fold<int>(0, (sum, e) => sum + e.riskScore) /
                totalScans)
            .round();
    final cleanCount = _recentScans.where((e) => e.riskScore >= 75).length;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: RefreshIndicator(
          color: p.brandGreen,
          backgroundColor: p.card,
          onRefresh: _loadRecentScans,
          child: ResponsiveFrame(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),

                  // Brand Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(child: WillowBrandHeader()),
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(100),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProfileScreen(),
                            ),
                          );
                        },
                        child: Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.container.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                            border: Border.all(color: p.border, width: 1),
                          ),
                          child: Text(
                            initials,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Welcome Heading
                  Text(
                    '${_greetingText()}, ${username.toUpperCase()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.brandGreen,
                      letterSpacing: 0.55,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Small choices.\nA little more clarity.',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.5,
                      height: 1.15,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Main Content Area
                  WillowCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    borderRadius: 28,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Scan Invitation Hero Card
                        WillowPressScale(
                          onTap: widget.onGoToScan,
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: p.actionGreen,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: p.cardShadow,
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  right: -20,
                                  top: -30,
                                  child: Container(
                                    width: 160,
                                    height: 160,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white
                                          .withValues(alpha: 0.09),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: -10,
                                  bottom: -20,
                                  child: Container(
                                    width: 100,
                                    height: 100,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white
                                          .withValues(alpha: 0.06),
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 44,
                                            height: 44,
                                            alignment: Alignment.center,
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.16),
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                            child: const Icon(
                                              Icons.qr_code_scanner_rounded,
                                              color: Colors.white,
                                              size: 26,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                const Text(
                                                  "What's in your basket?",
                                                  style: TextStyle(
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Scan a label. Understand the ingredients.',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w400,
                                                    color: Colors.white
                                                        .withValues(alpha: 0.86),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      ElevatedButton(
                                        onPressed: widget.onGoToScan,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.white,
                                          foregroundColor:
                                              AppTheme.brandForestGreen,
                                          minimumSize:
                                              const Size(double.infinity, 46),
                                          shape: const StadiumBorder(),
                                          elevation: 0,
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                'Scan a product',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Compact Bento Metrics Strip (inspired by 21st.dev Stats Bento #25311)
                        if (totalScans > 0) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _buildBentoPill(
                                  label: 'Scanned',
                                  value: totalScans,
                                  p: p,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildBentoPill(
                                  label: 'Avg. Score',
                                  value: avgScore,
                                  suffix: '/100',
                                  p: p,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _buildBentoPill(
                                  label: 'Clean 75+',
                                  value: cleanCount,
                                  p: p,
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),

                        // FSSAI Ingredient Compendium Entry Card
                        WillowPressScale(
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const FssaiGlossaryScreen(),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: p.container.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: p.pillLight,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.menu_book_rounded,
                                    color: p.brandGreen,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'FSSAI Ingredient Compendium',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: p.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Decode INS additives, dyes & official safety citations',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: p.brandGreen,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Recently Scanned Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Recently scanned',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: p.textPrimary,
                                ),
                              ),
                            ),
                            if (_recentScans.isNotEmpty)
                              TextButton(
                                onPressed: widget.onGoToHistory,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(48, 36),
                                ),
                                child: Text(
                                  'View all',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: p.brandGreen,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: WillowSkeletonGroup(lines: 3),
                          )
                        else if (_loadError != null && _recentScans.isEmpty)
                          WillowErrorCard(
                            message: _loadError!,
                            onRetry: () {
                              setState(() => _isLoading = true);
                              _loadRecentScans();
                            },
                          )
                        else if (_recentScans.isEmpty)
                          WillowSearchEmptyState(
                            icon: Icons.document_scanner_outlined,
                            title: 'No products scanned yet',
                            subtitle:
                                'Scan any food packaging or ingredient list.\nResults will appear here automatically.',
                            actionLabel: 'Scan your first label',
                            onAction: widget.onGoToScan,
                          )
                        else
                          Column(
                            children: _recentScans.take(3).map((item) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: WillowScanHistoryCard(
                                  item: item,
                                  onTap: () => _openScannedItem(item),
                                ),
                              );
                            }).toList(),
                          ),

                        const SizedBox(height: 18),
                        const WillowFooterNotice(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBentoPill({
    required String label,
    required int value,
    required WillowPalette p,
    String suffix = '',
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: p.container.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WillowAnimatedCounter(
            value: value,
            suffix: suffix,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w500,
              color: p.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
