import 'dart:math';
import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../services/ingredient_scanner_service.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_motion.dart';
import '../widgets/willow_ui.dart';

class _TopicFilter {
  final String id;
  final String label;
  final IconData icon;
  final Color accent;
  final List<String> keywords;

  const _TopicFilter({
    required this.id,
    required this.label,
    required this.icon,
    required this.accent,
    required this.keywords,
  });
}

/// Searchable, visual FSSAI Additive & Ingredient Compendium backed by `/api/ingredients`.
class FssaiGlossaryScreen extends StatefulWidget {
  final String? initialQuery;

  const FssaiGlossaryScreen({super.key, this.initialQuery});

  @override
  State<FssaiGlossaryScreen> createState() => _FssaiGlossaryScreenState();
}

class _FssaiGlossaryScreenState extends State<FssaiGlossaryScreen> {
  static const List<_TopicFilter> _topics = [
    _TopicFilter(
      id: 'all',
      label: 'All Topics',
      icon: Icons.auto_awesome_mosaic_rounded,
      accent: Color(0xFF4A6741),
      keywords: [],
    ),
    _TopicFilter(
      id: 'colours',
      label: 'Food Colours',
      icon: Icons.palette_rounded,
      accent: Color(0xFFD9534F),
      keywords: ['colour', 'color', 'dye'],
    ),
    _TopicFilter(
      id: 'preservatives',
      label: 'Preservatives',
      icon: Icons.science_rounded,
      accent: Color(0xFF7C4DFF),
      keywords: ['preservative', 'antioxidant', 'acidity'],
    ),
    _TopicFilter(
      id: 'sweeteners',
      label: 'Sweeteners',
      icon: Icons.icecream_rounded,
      accent: Color(0xFFE67E22),
      keywords: ['sweetener', 'sugar', 'carbohydrate'],
    ),
    _TopicFilter(
      id: 'fats',
      label: 'Oils & Fats',
      icon: Icons.water_drop_rounded,
      accent: Color(0xFFB8860B),
      keywords: ['fat', 'oil', 'emulsifier'],
    ),
    _TopicFilter(
      id: 'grains',
      label: 'Grains & Spices',
      icon: Icons.grass_rounded,
      accent: Color(0xFF2E7D32),
      keywords: ['grain', 'cereal', 'spice', 'legume', 'seed'],
    ),
    _TopicFilter(
      id: 'flavors',
      label: 'Flavor Enhancers',
      icon: Icons.local_fire_department_rounded,
      accent: Color(0xFFC0392B),
      keywords: ['flavor', 'flavour', 'mineral'],
    ),
  ];

  final _scanner = IngredientScannerService();
  final _rng = Random();
  late final TextEditingController _searchCtrl;

  List<FssaiIngredientEntry> _entries = [];
  bool _isLoading = true;
  String? _loadError;
  String _selectedRisk = 'all'; // 'all', 'high', 'watch', 'clean'
  String _selectedTopic = 'all';
  String _query = '';
  int _spotlightIndex = 0;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialQuery?.trim() ?? '';
    _searchCtrl = TextEditingController(text: initial);
    _query = initial.toLowerCase();
    _searchCtrl.addListener(() {
      if (!mounted) return;
      final next = _searchCtrl.text.trim().toLowerCase();
      if (next != _query) setState(() => _query = next);
    });
    _loadCompendium();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCompendium({bool forceRefresh = false}) async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _loadError = null;
      });
    }
    try {
      final list = await _scanner.getIngredientsCompendium(
        forceRefresh: forceRefresh,
      );
      if (!mounted) return;
      setState(() {
        _entries = list;
        _isLoading = false;
        if (list.isNotEmpty) {
          _spotlightIndex = _spotlightIndex % list.length;
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _loadError = 'Could not load FSSAI compendium. Tap retry.';
      });
    }
  }

  void _shuffleSpotlight() {
    if (_entries.length <= 1) return;
    int next = _spotlightIndex;
    for (int i = 0; i < 6 && next == _spotlightIndex; i++) {
      next = _rng.nextInt(_entries.length);
    }
    setState(() => _spotlightIndex = next);
  }

  List<FssaiIngredientEntry> get _filteredEntries {
    final activeTopic = _topics.firstWhere(
      (t) => t.id == _selectedTopic,
      orElse: () => _topics.first,
    );

    return _entries.where((e) {
      if (_selectedRisk != 'all' && e.riskLevel.toLowerCase() != _selectedRisk) {
        return false;
      }
      if (activeTopic.keywords.isNotEmpty) {
        final catLower = e.category.toLowerCase();
        final nameLower = e.canonicalName.toLowerCase();
        final matchesTopic = activeTopic.keywords.any(
          (k) => catLower.contains(k) || nameLower.contains(k),
        );
        if (!matchesTopic) return false;
      }
      if (_query.isNotEmpty) {
        final match = e.canonicalName.toLowerCase().contains(_query) ||
            e.category.toLowerCase().contains(_query) ||
            e.healthEffects.toLowerCase().contains(_query) ||
            e.fssaiRef.toLowerCase().contains(_query);
        if (!match) return false;
      }
      return true;
    }).toList();
  }

  static String? _extractAdditiveCode(String canonicalName) {
    final m = RegExp(r'\b((?:INS|E)\s*\d{3,4}[a-z]?)\b', caseSensitive: false)
        .firstMatch(canonicalName);
    return m?.group(1)?.toUpperCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  static IconData _categoryIcon(String category) {
    final c = category.toLowerCase();
    if (c.contains('colour') || c.contains('color')) return Icons.palette_rounded;
    if (c.contains('preservative') || c.contains('antioxidant')) {
      return Icons.science_rounded;
    }
    if (c.contains('sweetener') || c.contains('carb')) {
      return Icons.icecream_rounded;
    }
    if (c.contains('fat') || c.contains('oil')) return Icons.water_drop_rounded;
    if (c.contains('grain') || c.contains('cereal') || c.contains('legume')) {
      return Icons.grass_rounded;
    }
    if (c.contains('spice') || c.contains('flavor')) {
      return Icons.local_fire_department_rounded;
    }
    if (c.contains('seed')) return Icons.spa_rounded;
    return Icons.biotech_rounded;
  }

  ({Color fg, Color bg, String label, IconData icon}) _riskStyle(
    String level,
    WillowPalette p,
  ) {
    switch (level.toLowerCase()) {
      case 'high':
        return (
          fg: p.scoreTerracotta,
          bg: p.scoreTerracottaSoft,
          label: 'High Risk',
          icon: Icons.warning_amber_rounded,
        );
      case 'watch':
        return (
          fg: p.scoreAmber,
          bg: p.scoreAmber.withValues(alpha: 0.14),
          label: 'Watch',
          icon: Icons.visibility_outlined,
        );
      default:
        return (
          fg: p.scoreGreen,
          bg: p.pillLight,
          label: 'Clean',
          icon: Icons.eco_rounded,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final filtered = _filteredEntries;
    final highCount =
        _entries.where((e) => e.riskLevel.toLowerCase() == 'high').length;
    final watchCount =
        _entries.where((e) => e.riskLevel.toLowerCase() == 'watch').length;
    final cleanCount =
        _entries.where((e) => e.riskLevel.toLowerCase() == 'clean').length;
    final total = _entries.length;
    final spotlight =
        _entries.isNotEmpty ? _entries[_spotlightIndex % _entries.length] : null;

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
                      child: Text(
                        'FSSAI Compendium',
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
                      onTap: _isLoading
                          ? null
                          : () => _loadCompendium(forceRefresh: true),
                      backgroundColor: p.container,
                      boxShadow: null,
                      child: Icon(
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Additives & Ingredients',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.5,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Explore INS codes, synthetic dyes, sweeteners, and FSSAI safety science.',
                        style: TextStyle(fontSize: 13, color: p.textMuted),
                      ),
                      const SizedBox(height: 14),

                      // Interactive Risk-Spectrum Summary Bar
                      if (total > 0) ...[
                        _buildRiskSpectrumCard(
                          p: p,
                          highCount: highCount,
                          watchCount: watchCount,
                          cleanCount: cleanCount,
                          total: total,
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Fun Additive Spotlight Discovery Card
                      if (spotlight != null && _query.isEmpty) ...[
                        _buildSpotlightCard(spotlight, p),
                        const SizedBox(height: 14),
                      ],

                      // Search input
                      Container(
                        constraints: const BoxConstraints(minHeight: 46),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: p.card,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: p.border),
                          boxShadow: p.subtleShadow,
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
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  hintText: 'Search INS code, additive or category',
                                  hintStyle: TextStyle(
                                    fontSize: 13,
                                    color: p.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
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
                                onPressed: () => _searchCtrl.clear(),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Vibrant Topic Pills
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            for (final topic in _topics) ...[
                              _buildTopicPill(topic, p),
                              const SizedBox(width: 8),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Risk Filter Chips
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            WillowFilterChip(
                              label: 'All',
                              count: total,
                              isSelected: _selectedRisk == 'all',
                              onTap: () => setState(() => _selectedRisk = 'all'),
                            ),
                            const SizedBox(width: 8),
                            WillowFilterChip(
                              label: 'High Risk',
                              count: highCount,
                              isSelected: _selectedRisk == 'high',
                              onTap: () =>
                                  setState(() => _selectedRisk = 'high'),
                            ),
                            const SizedBox(width: 8),
                            WillowFilterChip(
                              label: 'Watch',
                              count: watchCount,
                              isSelected: _selectedRisk == 'watch',
                              onTap: () =>
                                  setState(() => _selectedRisk = 'watch'),
                            ),
                            const SizedBox(width: 8),
                            WillowFilterChip(
                              label: 'Clean',
                              count: cleanCount,
                              isSelected: _selectedRisk == 'clean',
                              onTap: () =>
                                  setState(() => _selectedRisk = 'clean'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      if (_isLoading)
                        const WillowCard(
                          borderRadius: 20,
                          boxShadow: null,
                          child: WillowSkeletonGroup(lines: 4),
                        )
                      else if (_loadError != null && _entries.isEmpty)
                        WillowErrorCard(
                          message: _loadError!,
                          onRetry: () => _loadCompendium(forceRefresh: true),
                        )
                      else if (filtered.isEmpty)
                        WillowSearchEmptyState(
                          icon: Icons.menu_book_outlined,
                          title: _query.isNotEmpty
                              ? 'No entries matching "${_searchCtrl.text.trim()}"'
                              : 'No entries in this filter',
                          subtitle:
                              'Reset search, topic, or risk tier to explore all FSSAI entries.',
                          actionLabel: 'Show All Entries',
                          onAction: () {
                            _searchCtrl.clear();
                            setState(() {
                              _selectedRisk = 'all';
                              _selectedTopic = 'all';
                            });
                          },
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final entry in filtered)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildIngredientCard(
                                  entry,
                                  p,
                                  initiallyExpanded: filtered.length <= 2,
                                ),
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

  Widget _buildRiskSpectrumCard({
    required WillowPalette p,
    required int highCount,
    required int watchCount,
    required int cleanCount,
    required int total,
  }) {
    return WillowCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      boxShadow: null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Safety Spectrum ($total entries)',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              Text(
                'Tap bar to filter',
                style: TextStyle(fontSize: 11, color: p.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: SizedBox(
              height: 12,
              child: Row(
                children: [
                  if (highCount > 0)
                    Expanded(
                      flex: highCount,
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRisk = 'high'),
                        child: Container(color: p.scoreTerracotta),
                      ),
                    ),
                  if (watchCount > 0)
                    Expanded(
                      flex: watchCount,
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRisk = 'watch'),
                        child: Container(color: p.scoreAmber),
                      ),
                    ),
                  if (cleanCount > 0)
                    Expanded(
                      flex: cleanCount,
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedRisk = 'clean'),
                        child: Container(color: p.scoreGreen),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _spectrumLegendDot(
                color: p.scoreTerracotta,
                label: 'High Risk ($highCount)',
                p: p,
              ),
              _spectrumLegendDot(
                color: p.scoreAmber,
                label: 'Watch ($watchCount)',
                p: p,
              ),
              _spectrumLegendDot(
                color: p.scoreGreen,
                label: 'Clean ($cleanCount)',
                p: p,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _spectrumLegendDot({
    required Color color,
    required String label,
    required WillowPalette p,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: p.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildSpotlightCard(FssaiIngredientEntry entry, WillowPalette p) {
    final style = _riskStyle(entry.riskLevel, p);
    final code = _extractAdditiveCode(entry.canonicalName);

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      child: Container(
        key: ValueKey('spotlight-${entry.id}'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              style.fg.withValues(alpha: 0.16),
              p.card,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: style.fg.withValues(alpha: 0.38)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: style.fg,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 12, color: Colors.white),
                      SizedBox(width: 4),
                      Text(
                        'ADDITIVE SPOTLIGHT',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                InkWell(
                  onTap: _shuffleSpotlight,
                  borderRadius: BorderRadius.circular(100),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.shuffle_rounded,
                            size: 13, color: p.textPrimary),
                        const SizedBox(width: 4),
                        Text(
                          'Shuffle',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: p.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.canonicalName,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: p.textPrimary,
                    ),
                  ),
                ),
                if (code != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: style.bg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      code,
                      style: AppTheme.tabularStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: style.fg,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            Text(
              entry.healthEffects,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                color: p.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  _categoryIcon(entry.category),
                  size: 14,
                  color: style.fg,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${entry.category} · ${style.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: style.fg,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    _searchCtrl.text = entry.canonicalName;
                    setState(() {
                      _selectedRisk = 'all';
                      _selectedTopic = 'all';
                    });
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 30),
                  ),
                  child: Text(
                    'Inspect →',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: style.fg,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopicPill(_TopicFilter topic, WillowPalette p) {
    final selected = _selectedTopic == topic.id;
    return GestureDetector(
      onTap: () => setState(() => _selectedTopic = topic.id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? topic.accent : topic.accent.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: selected
                ? topic.accent
                : topic.accent.withValues(alpha: 0.30),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              topic.icon,
              size: 14,
              color: selected ? Colors.white : topic.accent,
            ),
            const SizedBox(width: 6),
            Text(
              topic.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : p.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientCard(
    FssaiIngredientEntry entry,
    WillowPalette p, {
    bool initiallyExpanded = false,
  }) {
    final style = _riskStyle(entry.riskLevel, p);
    final code = _extractAdditiveCode(entry.canonicalName);

    return WillowAccordionCard(
      initiallyExpanded: initiallyExpanded,
      borderColor: style.fg.withValues(alpha: 0.38),
      leading: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: style.bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(_categoryIcon(entry.category), color: style.fg, size: 19),
      ),
      title: Text(
        entry.canonicalName,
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
              color: style.bg,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(style.icon, size: 11, color: style.fg),
                const SizedBox(width: 4),
                Text(
                  style.label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: style.fg,
                  ),
                ),
              ],
            ),
          ),
          if (code != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: p.brandGreen.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(100),
              ),
              child: Text(
                code,
                style: AppTheme.tabularStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: p.brandGreen,
                ),
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: p.container,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              entry.category,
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
          if (entry.healthEffects.isNotEmpty) ...[
            Text(
              entry.healthEffects,
              style: TextStyle(
                fontSize: 12.5,
                color: p.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (entry.fssaiRef.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: p.container,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.gavel_rounded, size: 13, color: p.brandGreen),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      entry.fssaiRef,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.brandGreen,
                      ),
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
