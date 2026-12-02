import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semantic botanical color tokens that adapt automatically between Light and Dark mode.
@immutable
class WillowPalette extends ThemeExtension<WillowPalette> {
  final Color canvas;
  final Color container;
  final Color card;
  final Color cardGlass;
  final Color border;
  final Color borderSoft;
  final Color textPrimary;
  final Color textMuted;
  final Color brandGreen;
  final Color actionGreen;
  final Color pillLight;
  final Color pillText;
  final Color scoreGreen;
  final Color scoreAmber;
  final Color scoreTerracotta;
  final Color scoreTerracottaSoft;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> subtleShadow;

  const WillowPalette({
    required this.canvas,
    required this.container,
    required this.card,
    required this.cardGlass,
    required this.border,
    required this.borderSoft,
    required this.textPrimary,
    required this.textMuted,
    required this.brandGreen,
    required this.actionGreen,
    required this.pillLight,
    required this.pillText,
    required this.scoreGreen,
    required this.scoreAmber,
    required this.scoreTerracotta,
    required this.scoreTerracottaSoft,
    required this.cardShadow,
    required this.subtleShadow,
  });

  static const WillowPalette light = WillowPalette(
    canvas: AppTheme.canvasSand,
    container: AppTheme.containerSand,
    card: AppTheme.cardCream,
    cardGlass: AppTheme.cardCreamGlass,
    border: AppTheme.borderLinen,
    borderSoft: AppTheme.borderLinenSoft,
    textPrimary: AppTheme.textForestObsidian,
    textMuted: AppTheme.textWarmEarthGrey,
    brandGreen: AppTheme.brandForestGreen,
    actionGreen: AppTheme.actionSageGreen,
    pillLight: AppTheme.pillSageLight,
    pillText: AppTheme.brandForestGreen,
    scoreGreen: AppTheme.scoreGreen,
    scoreAmber: AppTheme.scoreAmber,
    scoreTerracotta: AppTheme.scoreTerracotta,
    scoreTerracottaSoft: AppTheme.scoreTerracottaSoft,
    cardShadow: AppTheme.cardShadow,
    subtleShadow: AppTheme.subtleShadow,
  );

  /// Inspired by 21st.dev "Green Notes" dark botanical parchment tokens.
  static const WillowPalette dark = WillowPalette(
    canvas: Color(0xFF171A18),
    container: Color(0xFF232825),
    card: Color(0xFF1E2220),
    cardGlass: Color(0xD91E2220),
    border: Color(0xFF313834),
    borderSoft: Color(0x80313834),
    textPrimary: Color(0xFFE8E3DA),
    textMuted: Color(0xFFA39F97),
    brandGreen: Color(0xFF79A88C),
    actionGreen: Color(0xFF5D876E),
    pillLight: Color(0xFF26352C),
    pillText: Color(0xFFAAD1B8),
    scoreGreen: Color(0xFF5A8F6E),
    scoreAmber: Color(0xFFD0944E),
    scoreTerracotta: Color(0xFFC47763),
    scoreTerracottaSoft: Color(0x26C47763),
    cardShadow: [
      BoxShadow(
        color: Color(0x40000000),
        blurRadius: 18,
        offset: Offset(0, 6),
      ),
    ],
    subtleShadow: [
      BoxShadow(
        color: Color(0x2B000000),
        blurRadius: 10,
        offset: Offset(0, 2),
      ),
    ],
  );

  Color scoreColor(int score) {
    if (score >= 75) return scoreGreen;
    if (score >= 50) return scoreAmber;
    return scoreTerracotta;
  }

  @override
  WillowPalette copyWith({
    Color? canvas,
    Color? container,
    Color? card,
    Color? cardGlass,
    Color? border,
    Color? borderSoft,
    Color? textPrimary,
    Color? textMuted,
    Color? brandGreen,
    Color? actionGreen,
    Color? pillLight,
    Color? pillText,
    Color? scoreGreen,
    Color? scoreAmber,
    Color? scoreTerracotta,
    Color? scoreTerracottaSoft,
    List<BoxShadow>? cardShadow,
    List<BoxShadow>? subtleShadow,
  }) {
    return WillowPalette(
      canvas: canvas ?? this.canvas,
      container: container ?? this.container,
      card: card ?? this.card,
      cardGlass: cardGlass ?? this.cardGlass,
      border: border ?? this.border,
      borderSoft: borderSoft ?? this.borderSoft,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      brandGreen: brandGreen ?? this.brandGreen,
      actionGreen: actionGreen ?? this.actionGreen,
      pillLight: pillLight ?? this.pillLight,
      pillText: pillText ?? this.pillText,
      scoreGreen: scoreGreen ?? this.scoreGreen,
      scoreAmber: scoreAmber ?? this.scoreAmber,
      scoreTerracotta: scoreTerracotta ?? this.scoreTerracotta,
      scoreTerracottaSoft: scoreTerracottaSoft ?? this.scoreTerracottaSoft,
      cardShadow: cardShadow ?? this.cardShadow,
      subtleShadow: subtleShadow ?? this.subtleShadow,
    );
  }

  @override
  WillowPalette lerp(ThemeExtension<WillowPalette>? other, double t) {
    if (other is! WillowPalette) return this;
    return WillowPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      container: Color.lerp(container, other.container, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardGlass: Color.lerp(cardGlass, other.cardGlass, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSoft: Color.lerp(borderSoft, other.borderSoft, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      brandGreen: Color.lerp(brandGreen, other.brandGreen, t)!,
      actionGreen: Color.lerp(actionGreen, other.actionGreen, t)!,
      pillLight: Color.lerp(pillLight, other.pillLight, t)!,
      pillText: Color.lerp(pillText, other.pillText, t)!,
      scoreGreen: Color.lerp(scoreGreen, other.scoreGreen, t)!,
      scoreAmber: Color.lerp(scoreAmber, other.scoreAmber, t)!,
      scoreTerracotta: Color.lerp(scoreTerracotta, other.scoreTerracotta, t)!,
      scoreTerracottaSoft:
          Color.lerp(scoreTerracottaSoft, other.scoreTerracottaSoft, t)!,
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
      subtleShadow: t < 0.5 ? subtleShadow : other.subtleShadow,
    );
  }
}

/// Persists Light / Dark / System appearance preference across app restarts.
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController _instance = ThemeController._();
  factory ThemeController() => _instance;

  static const _prefKey = 'willow_theme_mode';
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'dark') {
        _mode = ThemeMode.dark;
      } else if (saved == 'system') {
        _mode = ThemeMode.system;
      } else {
        _mode = ThemeMode.light;
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode next) async {
    if (_mode == next) return;
    _mode = next;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = switch (next) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };
      await prefs.setString(_prefKey, raw);
    } catch (_) {}
  }
}

/// Willow Botanical Design System Tokens & ThemeData.
class AppTheme {
  AppTheme._();

  // ── Core Botanical Palette ──────────────────────────────────
  static const Color canvasSand = Color(0xFFF4EFE8);
  static const Color containerSand = Color(0xFFE9E3D9);
  static const Color cardCream = Color(0xFFFAF7F2);
  static const Color cardCreamGlass = Color(0xD9FAF7F2);

  static const Color borderLinen = Color(0xFFD6CFC3);
  static const Color borderLinenSoft = Color(0x80D6CFC3);

  static const Color textForestObsidian = Color(0xFF252F29);
  static const Color textWarmEarthGrey = Color(0xFF6B655E);
  static const Color brandForestGreen = Color(0xFF46614F);
  static const Color actionSageGreen = Color(0xFF607A67);
  static const Color pillSageLight = Color(0xFFE2E7DC);

  // Decorative background watermarks
  static const Color watermarkWarm = Color(0x4DE9E3D9);
  static const Color watermarkSage = Color(0x33D6CFC3);

  // ── Score & Semantic Colors ─────────────────────────────────
  static const Color scoreGreen = brandForestGreen;
  static const Color scoreAmber = Color(0xFFB37939);
  static const Color scoreTerracotta = Color(0xFFA45F4D);
  static const Color scoreTerracottaSoft = Color(0x1FA45F4D);

  // Camera Viewport
  static const Color cameraBg = textForestObsidian;

  // ── Shadows ─────────────────────────────────────────────────
  static const List<BoxShadow> cardShadow = [
    BoxShadow(
      color: Color(0x14252F29),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> subtleShadow = [
    BoxShadow(
      color: Color(0x0D252F29),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  // ── Overlay Gradient (Scan Viewport) ────────────────────────
  static const LinearGradient cameraOverlayGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x99252F29),
      Color(0x4D252F29),
      Color(0xB3252F29),
    ],
  );

  /// 21st.dev smooth deceleration curve `[0.23, 1, 0.32, 1]`.
  static const Curve easeOutQuint = Cubic(0.23, 1.0, 0.32, 1.0);

  /// Returns active [WillowPalette] for current brightness context.
  static WillowPalette palette(BuildContext context) {
    return Theme.of(context).extension<WillowPalette>() ?? WillowPalette.light;
  }

  /// Helper style with `tabularFigures` so animating counters never jitter horizontally.
  static TextStyle tabularStyle({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  // ── Score Helpers ───────────────────────────────────────────
  static Color scoreColor(int score) {
    if (score >= 75) return scoreGreen;
    if (score >= 50) return scoreAmber;
    return scoreTerracotta;
  }

  static String scoreLabel(int score) {
    if (score >= 75) return 'Great choice';
    if (score >= 50) return 'Moderate choice';
    return 'Room to improve';
  }

  /// Max width for centered content on tablet, desktop, and web viewports.
  static const double maxContentWidth = 640.0;

  // ── ThemeData ───────────────────────────────────────────────
  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        palette: WillowPalette.light,
      );

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        palette: WillowPalette.dark,
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required WillowPalette palette,
  }) {
    final baseTheme =
        brightness == Brightness.dark ? ThemeData.dark() : ThemeData.light();
    final baseTextTheme = baseTheme.textTheme.apply(
          bodyColor: palette.textPrimary,
          displayColor: palette.textPrimary,
        );
    final outlineBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: palette.border, width: 1.5),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      extensions: [palette],
      colorScheme: ColorScheme.fromSeed(
        seedColor: palette.actionGreen,
        brightness: brightness,
        primary: palette.actionGreen,
        onPrimary: Colors.white,
        secondary: palette.brandGreen,
        onSecondary: Colors.white,
        error: palette.scoreTerracotta,
        onError: Colors.white,
        surface: palette.card,
        onSurface: palette.textPrimary,
        surfaceContainerHighest: palette.container,
      ),
      scaffoldBackgroundColor: palette.canvas,
      fontFamily: GoogleFonts.inter().fontFamily,
      textTheme: GoogleFonts.interTextTheme(baseTextTheme),
      cardTheme: CardThemeData(
        color: palette.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: palette.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.card,
        border: outlineBorder,
        enabledBorder: outlineBorder,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.actionGreen, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.scoreTerracotta, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: palette.scoreTerracotta, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        hintStyle: TextStyle(color: palette.textMuted, fontSize: 14),
      ),
    );
  }
}

/// Constrains child width on wide desktop/web screens while staying full-width on mobile.
class ResponsiveFrame extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final bool shrinkWrapHeight;

  const ResponsiveFrame({
    super.key,
    required this.child,
    this.maxWidth = AppTheme.maxContentWidth,
    this.shrinkWrapHeight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: shrinkWrapHeight ? 1.0 : null,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
