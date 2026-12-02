import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../model/scan_model.dart';

/// A single dietary or allergen rule tracked by Willow's watchlist.
@immutable
class DietaryRule {
  final String id;
  final String label;
  final String description;
  final List<String> keywords;

  const DietaryRule({
    required this.id,
    required this.label,
    required this.description,
    required this.keywords,
  });
}

/// Result of matching an active [DietaryRule] against a scanned product.
@immutable
class WatchlistMatch {
  final DietaryRule rule;
  final List<String> matchedTokens;

  const WatchlistMatch({
    required this.rule,
    required this.matchedTokens,
  });
}

/// Manages user-selected dietary & ingredient alerts backed by `SharedPreferences`.
class DietaryWatchlistService extends ChangeNotifier {
  DietaryWatchlistService._();
  static final DietaryWatchlistService _instance = DietaryWatchlistService._();
  factory DietaryWatchlistService() => _instance;

  static const _prefKey = 'willow_dietary_watchlist_v1';

  static const List<DietaryRule> availableRules = [
    DietaryRule(
      id: 'palm_oil',
      label: 'Palm Oil Free',
      description: 'Flags refined palm oil, palmolein, and palm kernel fat.',
      keywords: ['palm oil', 'palmolein', 'palm kernel', 'palm fat'],
    ),
    DietaryRule(
      id: 'artificial_sweeteners',
      label: 'No Artificial Sweeteners',
      description: 'Flags aspartame, sucralose, acesulfame K, and saccharin.',
      keywords: [
        'aspartame',
        'acesulfame',
        'sucralose',
        'saccharin',
        'neotame',
        'ins 950',
        'ins 951',
        'ins 955',
        'e950',
        'e951',
        'e955',
      ],
    ),
    DietaryRule(
      id: 'synthetic_colors',
      label: 'No Synthetic Colors',
      description: 'Flags tartrazine, sunset yellow, allura red, and INS dyes.',
      keywords: [
        'tartrazine',
        'sunset yellow',
        'allura red',
        'brilliant blue',
        'carmoisine',
        'ponceau',
        'ins 102',
        'ins 110',
        'ins 122',
        'ins 124',
        'ins 129',
        'ins 133',
        'synthetic food colour',
        'synthetic food color',
      ],
    ),
    DietaryRule(
      id: 'gluten',
      label: 'Gluten Watch',
      description: 'Flags wheat, maida, barley, malt extract, and semolina.',
      keywords: [
        'wheat',
        'maida',
        'barley',
        'rye',
        'gluten',
        'malt',
        'semolina',
        'sooji',
        'suji',
      ],
    ),
    DietaryRule(
      id: 'dairy',
      label: 'Dairy / Lactose Watch',
      description: 'Flags milk solids, whey, lactose, butter, ghee, and paneer.',
      keywords: [
        'milk',
        'lactose',
        'whey',
        'casein',
        'butter',
        'ghee',
        'cheese',
        'cream',
        'paneer',
        'curd',
      ],
    ),
    DietaryRule(
      id: 'msg_sodium',
      label: 'No MSG / Flavour Enhancers',
      description: 'Flags monosodium glutamate (INS 621), INS 627, and INS 631.',
      keywords: [
        'msg',
        'monosodium glutamate',
        'ins 621',
        'e621',
        'ins 627',
        'ins 631',
        'disodium guanylate',
        'disodium inosinate',
        'yeast extract',
      ],
    ),
  ];

  final Set<String> _enabledIds = <String>{};

  Set<String> get enabledIds => Set.unmodifiable(_enabledIds);
  bool isEnabled(String id) => _enabledIds.contains(id);

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_prefKey) ?? const <String>[];
      _enabledIds
        ..clear()
        ..addAll(
          saved.where((id) => availableRules.any((r) => r.id == id)),
        );
      notifyListeners();
    } catch (_) {}
  }

  Future<void> toggleRule(String id) async {
    if (!availableRules.any((r) => r.id == id)) return;
    if (_enabledIds.contains(id)) {
      _enabledIds.remove(id);
    } else {
      _enabledIds.add(id);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    if (_enabledIds.isEmpty) return;
    _enabledIds.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefKey, _enabledIds.toList());
    } catch (_) {}
  }

  /// Evaluates active watchlist rules against all detected tokens of [analysis].
  List<WatchlistMatch> evaluateProduct(ProductAnalysis analysis) {
    if (_enabledIds.isEmpty) return const [];

    final tokens = <String>{
      ...analysis.allIngredients,
      ...analysis.flagged.map((f) => f.canonical),
      ...analysis.clean.map((c) => c.canonical),
    }.where((t) => t.trim().isNotEmpty).toList();

    final matches = <WatchlistMatch>[];
    for (final rule in availableRules) {
      if (!_enabledIds.contains(rule.id)) continue;
      final hitTokens = <String>{};
      for (final token in tokens) {
        final lower = token.toLowerCase();
        for (final kw in rule.keywords) {
          final matched = kw.length <= 4 && !kw.contains(' ')
              ? RegExp(r'\b' + RegExp.escape(kw) + r'\b').hasMatch(lower)
              : lower.contains(kw);
          if (matched) {
            hitTokens.add(token);
            break;
          }
        }
      }
      if (hitTokens.isNotEmpty) {
        matches.add(
          WatchlistMatch(rule: rule, matchedTokens: hitTokens.toList()),
        );
      }
    }
    return matches;
  }
}
