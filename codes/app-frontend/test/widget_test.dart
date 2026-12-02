import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:willow_app/main.dart';
import 'package:willow_app/model/scan_model.dart';
import 'package:willow_app/screens/auth/login_screen.dart';
import 'package:willow_app/screens/compare_products_screen.dart';
import 'package:willow_app/screens/fssai_glossary_screen.dart';
import 'package:willow_app/screens/main_navigation_screen.dart';
import 'package:willow_app/screens/profile_screen.dart';
import 'package:willow_app/screens/results_screen.dart';
import 'package:willow_app/services/auth_service.dart';
import 'package:willow_app/services/dietary_watchlist_service.dart';
import 'package:willow_app/theme/app_theme.dart';
import 'package:willow_app/widgets/willow_controls.dart';
import 'package:willow_app/widgets/results_sections.dart';
import 'package:willow_app/widgets/willow_motion.dart';
import 'package:willow_app/widgets/willow_progress.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await AuthService().logout();
  });

  group('ScanModel parsing & formatting', () {
    test('ProductAnalysis.fromJson handles double scores & missing optional fields', () {
      final analysis = ProductAnalysis.fromJson({
        'product_name': 'Masala Sev',
        'category': 'Namkeen / Fried Snacks',
        'risk_score': 42.4,
        'confidence': '80.5',
        'is_fallback': 0,
        'flagged': [
          {
            'canonical': 'Palm Oil',
            'risk_level': 'watch',
            'health_effects': 'High in saturated fat',
          }
        ],
        'clean': [],
        'unknown': ['Gram Flour'],
        'alternatives': [],
        'blended_score': 42.0,
      });

      expect(analysis.riskScore, 42);
      expect(analysis.confidence, 81);
      expect(analysis.displayScore, 42);
      expect(analysis.allIngredients, ['Palm Oil', 'Gram Flour']);
    });

    test('ScanHistoryItem parses UTC SQLite timestamps without timezone offset skew', () {
      final nowUtc = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      final sqliteTimestamp =
          '${nowUtc.year.toString().padLeft(4, '0')}-'
          '${nowUtc.month.toString().padLeft(2, '0')}-'
          '${nowUtc.day.toString().padLeft(2, '0')} '
          '${nowUtc.hour.toString().padLeft(2, '0')}:'
          '${nowUtc.minute.toString().padLeft(2, '0')}:'
          '${nowUtc.second.toString().padLeft(2, '0')}';

      final item = ScanHistoryItem.fromJson({
        'id': 1,
        'product_name': 'Test Snack',
        'category': 'Namkeen',
        'risk_score': 65,
        'confidence': 80,
        'is_favorite': false,
        'created_at': sqliteTimestamp,
      });

      expect(item.timeAgo, anyOf('5m ago', '4m ago', '6m ago'));
    });

    test('AlternativeSwap.fromJson derives Budget band for ₹35 and ₹45 items', () {
      final budgetSwap = AlternativeSwap.fromJson({
        'name': 'Buttermilk',
        'score': 85,
        'price': '₹35 / bottle',
      });
      final premiumSwap = AlternativeSwap.fromJson({
        'name': 'Artisanal Almond Mix',
        'score': 88,
        'price': '₹220 / pack',
      });

      expect(budgetSwap.priceBand, 'Budget');
      expect(premiumSwap.priceBand, 'Premium');
    });
  });

  group('AuthService guest state', () {
    test('continueAsGuest sets guest mode without fabricating a named user', () async {
      final auth = AuthService();
      await auth.continueAsGuest();

      expect(auth.isAuthenticated, isTrue);
      expect(auth.isGuest, isTrue);
      expect(auth.currentUser, isNull);
    });
  });

  group('Widget rendering & overflow checks', () {
    testWidgets('WillowApp renders LoginScreen cleanly when signed out',
        (WidgetTester tester) async {
      await tester.pumpWidget(const WillowApp());
      await tester.pump();

      expect(find.byType(WillowApp), findsOneWidget);
      expect(find.text('Welcome to Willow'), findsOneWidget);
      expect(find.text('Continue as guest'), findsOneWidget);
    });

    testWidgets('ProfileScreen shows Guest Mode Active card in guest mode',
        (WidgetTester tester) async {
      await AuthService().continueAsGuest();

      await tester.pumpWidget(
        const MaterialApp(home: ProfileScreen()),
      );
      await tester.pump();

      expect(find.text('Guest Mode Active'), findsOneWidget);
      expect(find.text('Sign In'), findsOneWidget);
      expect(find.text('Register'), findsOneWidget);
      expect(find.text('Alex'), findsNothing);
    });

    testWidgets('ResultsScreen score ring fits 42/100 and 100/100 without overflow',
        (WidgetTester tester) async {
      for (final score in [0, 42, 100]) {
        final analysis = ProductAnalysis(
          productName: 'Test Snack',
          category: 'Namkeen / Fried Snacks',
          riskScore: score,
          scoreLabel: 'Caution',
          confidence: 70,
          isFallback: false,
          flagged: const [],
          clean: const [],
          unknown: const [],
          alternatives: const [],
        );

        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(size: Size(320, 640)),
              child: ResultsScreen(analysis: analysis),
            ),
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('WILLOW SCORE'), findsOneWidget);
      }
    });

    testWidgets('LoginScreen opens Sign up tab directly when initialTabIndex is 1',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginScreen(initialTabIndex: 1),
        ),
      );
      await tester.pump();

      expect(find.text('USERNAME'), findsOneWidget);
      expect(find.text('Create account'), findsOneWidget);
    });

    testWidgets('WillowScoreRing respects disableAnimations and displays 42/100 cleanly',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: WillowScoreRing(
                score: 42,
                bottomCaption: 'WILLOW SCORE',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('WILLOW SCORE'), findsOneWidget);
      expect(find.text('42/100', findRichText: true), findsOneWidget);
    });

    testWidgets('WillowAccordionCard expands content and WillowSegmentedTabs switches tabs',
        (WidgetTester tester) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  WillowSegmentedTabs(
                    labels: const ['Log in', 'Sign up'],
                    selectedIndex: selected,
                    onChanged: (idx) => setState(() => selected = idx),
                  ),
                  const WillowAccordionCard(
                    leading: Icon(Icons.warning_amber_rounded),
                    title: Text('TBHQ (INS 319)'),
                    content: Text('Synthetic antioxidant concern'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Sign up'));
      await tester.pumpAndSettle();
      expect(selected, 1);

      await tester.tap(find.text('TBHQ (INS 319)'));
      await tester.pumpAndSettle();
      expect(find.text('Synthetic antioxidant concern'), findsOneWidget);
    });

    testWidgets('WillowThinkingShimmer and WillowSegmentedMeter render cleanly under Dark theme',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: Column(
              children: [
                WillowThinkingShimmer(
                  label: 'Cross-checking FSSAI rules…',
                  isThinking: true,
                ),
                WillowSegmentedMeter(
                  segments: [
                    WillowMeterSegment(
                      label: 'FSSAI Safety',
                      detail: '60% weight',
                      valueText: '82/100',
                      share: 0.6,
                      color: AppTheme.brandForestGreen,
                    ),
                    WillowMeterSegment(
                      label: 'Nutri-Score',
                      detail: '40% weight',
                      valueText: 'B',
                      share: 0.4,
                      color: AppTheme.scoreAmber,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      expect(find.text('FSSAI Safety'), findsOneWidget);
      expect(find.text('82/100'), findsOneWidget);
    });

    testWidgets('ThemeController updates ProfileScreen appearance cleanly',
        (WidgetTester tester) async {
      addTearDown(() => ThemeController().setMode(ThemeMode.light));
      await AuthService().continueAsGuest();

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeController().mode,
          home: const ProfileScreen(),
        ),
      );
      await tester.pump();

      expect(find.text('Botanical Theme'), findsOneWidget);
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(ThemeController().mode, ThemeMode.dark);
    });

    testWidgets('ResultsNutritionCard renders Nutri-Score, NOVA, and Macro breakdown',
        (WidgetTester tester) async {
      final analysis = ProductAnalysis.fromJson({
        'product_name': 'Oatmeal Bar',
        'category': 'Bakery / Biscuits',
        'risk_score': 78,
        'score_label': 'Great choice',
        'confidence': 88,
        'flagged': const [],
        'clean': const [
          {'canonical_name': 'Rolled Oats', 'raw_token': 'Oats'},
        ],
        'unknown': const [],
        'off_data': {
          'nutriscore_grade': 'b',
          'nova_group': 2,
          'health_tags': {
            'health_benefit': 'Whole grain source',
            'best_time_to_eat': 'Morning snack',
          },
          'nutrients': {
            'energy_kcal': 380,
            'proteins_g': 10.5,
            'carbohydrates_g': 58.0,
            'fat_g': 8.2,
            'sugars_g': 4.0,
            'saturated_fat_g': 1.2,
            'fiber_g': 7.5,
            'salt_g': 0.25,
          },
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ResultsScreen(analysis: analysis),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Nutri-Score'), findsOneWidget);
      expect(find.text('NOVA 2 · Culinary'), findsOneWidget);
      expect(find.text('Macronutrient Balance (per 100 g)'), findsOneWidget);
      expect(find.text('Whole grain source'), findsOneWidget);
      expect(
        (tester.getBottomRight(find.text('Per 100 g')).dx -
                tester.getBottomRight(find.text('Good')).dx)
            .abs(),
        lessThan(20),
      );
    });

    test('DietaryWatchlistService matches Palm Oil & avoids short-word false positives',
        () async {
      final watchlist = DietaryWatchlistService();
      await watchlist.clearAll();
      addTearDown(() async => watchlist.clearAll());

      await watchlist.toggleRule('palm_oil');
      await watchlist.toggleRule('msg_sodium');

      final product = ProductAnalysis.fromJson({
        'product_name': 'Instant Masala Snack',
        'category': 'Namkeen / Fried Snacks',
        'risk_score': 44,
        'flagged': const [],
        'clean': const [],
        'unknown': ['Refined Palm Oil', 'Natural Rosemary Message Leaf'],
      });

      final matches = watchlist.evaluateProduct(product);
      expect(matches.length, 1);
      expect(matches.first.rule.id, 'palm_oil');
      expect(matches.first.matchedTokens, contains('Refined Palm Oil'));
    });

    testWidgets('ResultsWatchlistBanner alerts when Profile watchlist matches product',
        (WidgetTester tester) async {
      final watchlist = DietaryWatchlistService();
      await watchlist.clearAll();
      await watchlist.toggleRule('palm_oil');
      addTearDown(() async => watchlist.clearAll());

      final analysis = ProductAnalysis.fromJson({
        'product_name': 'Spicy Bhujia',
        'category': 'Namkeen / Fried Snacks',
        'risk_score': 42,
        'flagged': const [
          {'canonical_name': 'Palmolein Oil', 'raw_token': 'Palmolein'},
        ],
        'clean': const [],
        'unknown': const [],
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: ResultsScreen(analysis: analysis),
        ),
      );
      await tester.pump();

      expect(find.text('Personal Watchlist Alert (1)'), findsOneWidget);
      expect(find.textContaining('Palm Oil Free'), findsOneWidget);
    });

    testWidgets('FssaiGlossaryScreen renders search and risk filters cleanly',
        (WidgetTester tester) async {
      final entry = FssaiIngredientEntry.fromJson({
        'id': 4,
        'canonical_name': 'Allura Red (E129 / INS 129)',
        'category': 'Synthetic Food Colour',
        'risk_level': 'high',
        'health_effects': 'Synthetic azo dye.',
        'fssai_ref': 'FSSAI Food Additives Regulation 2011',
      });
      expect(entry.riskLevel, 'high');

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const FssaiGlossaryScreen(initialQuery: 'INS 129'),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('FSSAI Compendium'), findsOneWidget);
      expect(find.text('High Risk'), findsOneWidget);
    });

    testWidgets('MainNavigationScreen anchors nav bar at bottom and renders Home/Scan/History',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthService().continueAsGuest();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MainNavigationScreen(),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Small choices.\nA little more clarity.'), findsOneWidget);
      expect(tester.getTopLeft(find.text('Home')).dy, greaterThan(800));
      expect(
        tester.getTopLeft(find.text('Small choices.\nA little more clarity.')).dy,
        lessThan(300),
      );

      await tester.tap(find.text('Scan'));
      await tester.pump();
      expect(find.text('Scan a product'), findsOneWidget);
      expect(
        tester.getSize(find.byType(WillowBorderBeam).first).width,
        lessThanOrEqualTo(320),
      );

      await tester.tap(find.text('History'));
      await tester.pump();
      expect(find.text('Scan history'), findsOneWidget);
    });

    testWidgets('ResultsNutritionCard renders Vision-OCR nutrition_data immediately',
        (WidgetTester tester) async {
      final analysis = ProductAnalysis.fromJson({
        'product_name': 'Engine Brand Mustard Oil Grade-1',
        'category': 'Cooking Oils & Ghee',
        'risk_score': 85,
        'confidence': 95,
        'flagged': const [],
        'clean': const [],
        'unknown': ['MUSTARD OIL (100%)'],
        'nutrition_data': {
          'calories_kcal': 892.7,
          'total_fat_g': 100.0,
          'saturated_fat_g': 5.0,
          'carbohydrates_g': 0.0,
          'protein_g': 0.0,
        },
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ResultsNutritionCard(analysis: analysis),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text('Per 100 g'), findsOneWidget);
      expect(find.text('892 kcal'), findsOneWidget);
      expect(find.text('5.0 g'), findsOneWidget);
      expect(find.text('Macronutrient Balance (per 100 g)'), findsOneWidget);
    });

    testWidgets('ResultsWhatIfSimulatorCard recalculates score with exact 20/9 weights',
        (WidgetTester tester) async {
      final analysis = ProductAnalysis.fromJson({
        'product_name': 'Neon Candy',
        'category': 'Sweets / Mithai',
        'risk_score': 56,
        'flagged': const [
          {
            'canonical': 'Tartrazine (E102 / INS 102)',
            'risk_level': 'high',
            'health_effects': 'Synthetic azo dye',
            'raw_token': 'tartrazine',
          },
          {
            'canonical': 'Palm Oil / Palmolein',
            'risk_level': 'watch',
            'health_effects': 'High palmitic acid',
            'raw_token': 'palm oil',
          },
        ],
        'clean': const [],
        'unknown': const [],
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ResultsWhatIfSimulatorCard(analysis: analysis),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('What-If Score Simulator'), findsOneWidget);
      expect(find.text('56 / 100'), findsOneWidget);

      await tester.tap(find.text('Tartrazine (E102 / INS 102)'));
      await tester.pumpAndSettle();

      // 85 - 9 = 76 (+20 pts over 56)
      expect(find.text('76 / 100'), findsOneWidget);
      expect(find.text('+20 pts'), findsOneWidget);
    });

    testWidgets('CompareProductsScreen renders winner banner and side-by-side metrics',
        (WidgetTester tester) async {
      final a = ProductAnalysis.fromJson({
        'product_name': 'Roasted Makhana',
        'category': 'Namkeen / Fried Snacks',
        'risk_score': 88,
        'flagged': const [],
        'clean': const [
          {'canonical': 'Fox Nuts (Makhana)', 'health_effects': 'High fiber', 'raw_token': 'makhana'},
        ],
        'unknown': const [],
      });
      final b = ProductAnalysis.fromJson({
        'product_name': 'Masala Chips',
        'category': 'Namkeen / Fried Snacks',
        'risk_score': 42,
        'flagged': const [
          {'canonical': 'Palm Oil', 'risk_level': 'watch', 'health_effects': 'Sat fat', 'raw_token': 'palm oil'},
        ],
        'clean': const [],
        'unknown': const [],
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: CompareProductsScreen(productA: a, productB: b),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Roasted Makhana wins by +46 pts'), findsOneWidget);
      expect(find.text('BETTER CHOICE'), findsOneWidget);
      expect(find.text('Safety Breakdown'), findsOneWidget);
    });
  });
}
