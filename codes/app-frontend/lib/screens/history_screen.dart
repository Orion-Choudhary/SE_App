import 'dart:async';
import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../services/auth_service.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_motion.dart';
import '../widgets/willow_ui.dart';
import 'compare_products_screen.dart';
import 'results_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _scanner = IngredientScannerService();
  final _auth = AuthService();
  final _searchCtrl = TextEditingController();

  List<ScanHistoryItem> _allHistory = [];
  bool _isLoading = true;
  bool _isFetching = false;
  String? _loadError;
  int _activeFilterIndex = 0; // 0: All, 1: 75+ score, 2: Saved
  String _searchQuery = '';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _loadHistory(showSpinner: true);
    _auth.addListener(_onAuthChanged);
    IngredientScannerService.historyVersion.addListener(_onAuthChanged);
    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _auth.removeListener(_onAuthChanged);
    IngredientScannerService.historyVersion.removeListener(_onAuthChanged);
    _searchCtrl.removeListener(_onSearchChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    if (!mounted) return;
    final next = _searchCtrl.text.trim().toLowerCase();
    if (next == _searchQuery) return;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted && next != _searchQuery) {
        setState(() => _searchQuery = next);
      }
    });
  }

  void _onAuthChanged() {
    if (mounted) _loadHistory(showSpinner: false);
  }

  Future<void> _loadHistory({bool showSpinner = false}) async {
    if (_isFetching) return;
    _isFetching = true;
    if (showSpinner && mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final items = await _scanner.getScanHistory(throwOnServerError: true);
      if (mounted) {
        setState(() {
          _allHistory = items;
          _isLoading = false;
          _loadError = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _loadError = 'Could not load scan history. Pull down to retry.';
        });
      }
    } finally {
      _isFetching = false;
    }
  }

  List<ScanHistoryItem> get _filteredHistory {
    return _allHistory.where((item) {
      if (_searchQuery.isNotEmpty) {
        final matchName = item.productName.toLowerCase().contains(_searchQuery);
        final matchCat = item.category.toLowerCase().contains(_searchQuery);
        if (!matchName && !matchCat) return false;
      }
      if (_activeFilterIndex == 1) return item.riskScore >= 75;
      if (_activeFilterIndex == 2) return item.isFavorite;
      return true;
    }).toList();
  }

  String get _sectionHeading {
    switch (_activeFilterIndex) {
      case 1:
        return 'High-Scoring Scans';
      case 2:
        return 'Saved Scans';
      default:
        return 'All Scans';
    }
  }

  void _cycleFilter() {
    setState(() {
      _activeFilterIndex = (_activeFilterIndex + 1) % 3;
    });
  }

  Future<void> _openCompareDialog() async {
    if (_allHistory.length < 2) {
      showWillowToast(
        context,
        'Scan at least 2 products to compare them head-to-head.',
        icon: Icons.compare_arrows_rounded,
      );
      return;
    }
    final p = AppTheme.palette(context);
    int idxA = 0;
    int idxB = 1;

    final confirmed = await showWillowAdaptiveSheet<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Head-to-Head Compare',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Select two products from your scan history to compare scores and flagged additives.',
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: idxA,
              decoration: InputDecoration(
                labelText: 'Product A',
                filled: true,
                fillColor: p.container,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: List.generate(
                _allHistory.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(
                    '${_allHistory[i].productName} (${_allHistory[i].riskScore})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              onChanged: (v) {
                if (v != null) setSheetState(() => idxA = v);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: idxB,
              decoration: InputDecoration(
                labelText: 'Product B',
                filled: true,
                fillColor: p.container,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: List.generate(
                _allHistory.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(
                    '${_allHistory[i].productName} (${_allHistory[i].riskScore})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              onChanged: (v) {
                if (v != null) setSheetState(() => idxB = v);
              },
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: idxA == idxB ? null : () => Navigator.pop(ctx, true),
              icon: const Icon(Icons.compare_arrows_rounded, size: 18),
              label: const Text('Compare Now'),
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CompareProductsScreen(
            productA: ProductAnalysis.fromHistoryItem(_allHistory[idxA]),
            productB: ProductAnalysis.fromHistoryItem(_allHistory[idxB]),
          ),
        ),
      );
    }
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
    final filtered = _filteredHistory;
    final totalScans = _allHistory.length;
    final avgScore = totalScans == 0
        ? 0
        : (_allHistory.fold<int>(0, (prev, e) => prev + e.riskScore) /
                totalScans)
            .round();
    final highScoresCount =
        _allHistory.where((e) => e.riskScore >= 75).length;
    final savedCount = _allHistory.where((e) => e.isFavorite).length;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: RefreshIndicator(
          color: p.brandGreen,
          backgroundColor: p.card,
          onRefresh: () => _loadHistory(showSpinner: false),
          child: ResponsiveFrame(
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand Header
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: WillowBrandHeader(iconContainerSize: 34),
                        ),
                        const SizedBox(width: 8),
                        if (_allHistory.length >= 2) ...[
                          Tooltip(
                            message: 'Compare two scans',
                            child: WillowCircleIconButton(
                              size: 40,
                              backgroundColor: p.pillLight,
                              boxShadow: null,
                              border: Border.all(
                                color: p.brandGreen.withValues(alpha: 0.35),
                              ),
                              onTap: _openCompareDialog,
                              child: Icon(
                                Icons.compare_arrows_rounded,
                                color: p.brandGreen,
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Tooltip(
                          message: 'Cycle filter ($_sectionHeading)',
                          child: WillowCircleIconButton(
                            size: 40,
                            backgroundColor: _activeFilterIndex != 0
                                ? p.pillLight
                                : p.container,
                            boxShadow: null,
                            border: Border.all(
                              color: _activeFilterIndex != 0
                                  ? p.brandGreen.withValues(alpha: 0.4)
                                  : p.border,
                            ),
                            onTap: _cycleFilter,
                            child: Icon(
                              Icons.filter_list_rounded,
                              color: _activeFilterIndex != 0
                                  ? p.brandGreen
                                  : p.textPrimary,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Page Heading
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scan history',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.5,
                            color: p.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'A little knowledge, saved for later.',
                          style: TextStyle(
                            fontSize: 13,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Stats Row with Number Ticker counters (#21511)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _buildStatCard(
                            value: totalScans,
                            label: 'Total scans',
                            p: p,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildStatCard(
                            value: totalScans > 0 ? avgScore : null,
                            label: 'Avg. score',
                            p: p,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildStatCard(
                            value: highScoresCount,
                            label: 'High scores',
                            p: p,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Main Content Container
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 22,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(28),
                        topRight: Radius.circular(28),
                      ),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Search Input
                        Container(
                          constraints: const BoxConstraints(minHeight: 46),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: p.canvas.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: p.border, width: 1),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: p.textMuted,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _searchCtrl,
                                  textAlignVertical: TextAlignVertical.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: p.textPrimary,
                                  ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText: 'Search products or categories',
                                    hintStyle: TextStyle(
                                      fontSize: 13,
                                      color: p.textMuted,
                                    ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    filled: false,
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 12),
                                  ),
                                ),
                              ),
                              if (_searchCtrl.text.isNotEmpty)
                                IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 16,
                                    color: p.textMuted,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 32,
                                    minHeight: 32,
                                  ),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Filter Chips with live counts (#22213)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: [
                              WillowFilterChip(
                                label: 'All scans',
                                count: totalScans,
                                isSelected: _activeFilterIndex == 0,
                                onTap: () =>
                                    setState(() => _activeFilterIndex = 0),
                              ),
                              const SizedBox(width: 8),
                              WillowFilterChip(
                                label: '75+ score',
                                count: highScoresCount,
                                isSelected: _activeFilterIndex == 1,
                                onTap: () =>
                                    setState(() => _activeFilterIndex = 1),
                              ),
                              const SizedBox(width: 8),
                              WillowFilterChip(
                                label: 'Saved',
                                count: savedCount,
                                isSelected: _activeFilterIndex == 2,
                                onTap: () =>
                                    setState(() => _activeFilterIndex = 2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (_isLoading)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: WillowSkeletonGroup(lines: 4),
                          )
                        else if (_loadError != null && _allHistory.isEmpty)
                          WillowErrorCard(
                            message: _loadError!,
                            onRetry: () => _loadHistory(showSpinner: true),
                          )
                        else if (filtered.isEmpty)
                          _buildEmptyState()
                        else
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      _sectionHeading,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: p.textPrimary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${filtered.length} products',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: p.brandGreen,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...filtered.map((item) {
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: WillowScanHistoryCard(
                                    item: item,
                                    onTap: () => _openScannedItem(item),
                                    backgroundColor:
                                        p.canvas.withValues(alpha: 0.35),
                                    showFavoriteIcon: true,
                                  ),
                                );
                              }),
                            ],
                          ),

                        const SizedBox(height: 16),
                        const WillowFooterNotice(showBrandPromise: false),
                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasAnyHistory = _allHistory.isNotEmpty;
    final isSearchingOrFiltering =
        _searchQuery.isNotEmpty || (_activeFilterIndex != 0 && hasAnyHistory);

    if (!isSearchingOrFiltering) {
      return const WillowSearchEmptyState(
        icon: Icons.history_rounded,
        title: 'No scan history yet',
        subtitle: 'Scan any food packaging to build your history log here.',
      );
    }

    final querySummary = _searchQuery.isNotEmpty
        ? 'No scans matching "${_searchCtrl.text.trim()}"'
        : 'No scans in "$_sectionHeading"';

    return WillowSearchEmptyState(
      icon: Icons.filter_alt_off_rounded,
      title: querySummary,
      subtitle: 'Try clearing your search or switching back to all scans.',
      actionLabel: 'Reset filters',
      onAction: () {
        _searchCtrl.clear();
        setState(() {
          _searchQuery = '';
          _activeFilterIndex = 0;
        });
      },
    );
  }

  Widget _buildStatCard({
    required int? value,
    required String label,
    required WillowPalette p,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border, width: 1),
        boxShadow: p.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: value != null
                ? WillowAnimatedCounter(
                    value: value,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  )
                : Text(
                    '—',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: p.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
