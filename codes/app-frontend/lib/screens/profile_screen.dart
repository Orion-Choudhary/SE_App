import 'dart:async';
import 'package:flutter/material.dart';
import '../config/app_config.dart';
import '../services/auth_service.dart';
import '../services/dietary_watchlist_service.dart';
import '../theme/app_theme.dart';
import '../widgets/willow_controls.dart';
import '../widgets/willow_motion.dart';
import '../widgets/willow_ui.dart';
import 'auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const _securityFeatures = <({
    IconData icon,
    String title,
    String subtitle,
  })>[
    (
      icon: Icons.shield_outlined,
      title: 'FSSAI Regulation Aligned',
      subtitle:
          'Ingredient harm rules are matched directly against Indian Food Safety Standards Compendium, not generic US/EU databases.',
    ),
    (
      icon: Icons.public_outlined,
      title: 'Open Food Facts Validated',
      subtitle:
          'Products are cross-referenced with Open Food Facts global database for NutriScore grades and NOVA processing levels.',
    ),
    (
      icon: Icons.lock_outline_rounded,
      title: 'Salted PBKDF2 Password Security',
      subtitle:
          'All passwords and session tokens are cryptographically secured with salted hashing and HS256 JWT signatures.',
    ),
    (
      icon: Icons.visibility_off_outlined,
      title: 'Zero Data Selling',
      subtitle:
          'Your food preferences and scan history remain private and are never monetized.',
    ),
  ];

  final _auth = AuthService();
  final _theme = ThemeController();
  final _watchlist = DietaryWatchlistService();

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onStateChange);
    _theme.addListener(_onStateChange);
    _watchlist.addListener(_onStateChange);
    if (_auth.token != null) {
      unawaited(_auth.refreshProfile());
    }
  }

  @override
  void dispose() {
    _auth.removeListener(_onStateChange);
    _theme.removeListener(_onStateChange);
    _watchlist.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    if (mounted) setState(() {});
  }

  void _openAuthScreen({int initialTabIndex = 0}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => LoginScreen(
          initialTabIndex: initialTabIndex,
          onLoginSuccess: () => Navigator.of(ctx).popUntil((r) => r.isFirst),
        ),
      ),
    );
  }

  int get _themeTabIndex => switch (_theme.mode) {
        ThemeMode.light => 0,
        ThemeMode.dark => 1,
        ThemeMode.system => 2,
      };

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final user = _auth.currentUser;
    final canPop = Navigator.of(context).canPop();
    final isSignedIn = !_auth.isGuest && user != null;

    return Scaffold(
      backgroundColor: p.canvas,
      appBar: AppBar(
        backgroundColor: p.card,
        elevation: 0,
        automaticallyImplyLeading: false,
        leading: canPop
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: p.textPrimary,
                ),
                onPressed: () => Navigator.of(context).maybePop(),
              )
            : null,
        title: Text(
          'Profile & Security',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ResponsiveFrame(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // User / Verification Card with subtle Shine Border when signed in (#18018)
                WillowBorderBeam(
                  enabled: isSignedIn,
                  borderRadius: 24,
                  strokeWidth: 1.8,
                  beamColor: p.actionGreen,
                  duration: const Duration(milliseconds: 3600),
                  child: WillowCard(
                    child: isSignedIn
                        ? Column(
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 64,
                                    height: 64,
                                    decoration: BoxDecoration(
                                      color: p.pillLight,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: p.brandGreen
                                            .withValues(alpha: 0.3),
                                        width: 2,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        user.username.isNotEmpty
                                            ? user.username[0].toUpperCase()
                                            : 'U',
                                        style: TextStyle(
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                          color: p.brandGreen,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          user.username,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                            color: p.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          user.email,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: p.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        const WillowStatusPill(
                                          label: 'FSSAI Verified Member',
                                          icon: Icons.verified_user_rounded,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              Divider(color: p.border),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildStatItem(
                                      'Products Scanned',
                                      user.scanCount,
                                      p,
                                    ),
                                  ),
                                  Container(
                                    width: 1,
                                    height: 36,
                                    color: p.border,
                                  ),
                                  Expanded(
                                    child: _buildStatItem(
                                      'Saved Favorites',
                                      user.favoriteCount,
                                      p,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  color: p.pillLight,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.eco_rounded,
                                  size: 32,
                                  color: p.brandGreen,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Guest Mode Active',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: p.brandGreen,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Sign in to synchronize your scans across devices and bookmark healthy swaps.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () =>
                                          _openAuthScreen(initialTabIndex: 0),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: p.actionGreen,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 48),
                                        shape: const StadiumBorder(),
                                        elevation: 0,
                                      ),
                                      child: const Text(
                                        'Sign In',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _openAuthScreen(initialTabIndex: 1),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: p.brandGreen,
                                        minimumSize: const Size(0, 48),
                                        side: BorderSide(
                                          color: p.border,
                                          width: 1.5,
                                        ),
                                        shape: const StadiumBorder(),
                                      ),
                                      child: const Text(
                                        'Register',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 22),

                Text(
                  'Appearance',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                WillowCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 20,
                  boxShadow: null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Botanical Theme',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Switch between warm parchment and dark slate.',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      const SizedBox(height: 12),
                      WillowSegmentedTabs(
                        labels: const ['Light', 'Dark', 'System'],
                        selectedIndex: _themeTabIndex,
                        height: 42,
                        onChanged: (idx) {
                          final next = switch (idx) {
                            1 => ThemeMode.dark,
                            2 => ThemeMode.system,
                            _ => ThemeMode.light,
                          };
                          unawaited(_theme.setMode(next));
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Dietary Watchlist',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: p.textPrimary,
                      ),
                    ),
                    WillowStatusPill(
                      label: '${_watchlist.enabledIds.length} active',
                      backgroundColor: _watchlist.enabledIds.isNotEmpty
                          ? p.pillLight
                          : p.container,
                      foregroundColor: _watchlist.enabledIds.isNotEmpty
                          ? p.pillText
                          : p.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                WillowCard(
                  padding: const EdgeInsets.all(14),
                  borderRadius: 20,
                  boxShadow: null,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Highlight specific allergens or ingredients automatically on every scan.',
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final rule
                              in DietaryWatchlistService.availableRules)
                            WillowFilterChip(
                              label: rule.label,
                              subtleVariant: true,
                              isSelected: _watchlist.isEnabled(rule.id),
                              onTap: () =>
                                  unawaited(_watchlist.toggleRule(rule.id)),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                Text(
                  'Trust, Safety & Security',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                WillowCard(
                  padding: const EdgeInsets.all(16),
                  borderRadius: 20,
                  boxShadow: null,
                  child: Column(
                    children: [
                      for (var i = 0; i < _securityFeatures.length; i++) ...[
                        if (i > 0) Divider(color: p.border, height: 24),
                        _buildSecurityRow(
                          icon: _securityFeatures[i].icon,
                          title: _securityFeatures[i].title,
                          subtitle: _securityFeatures[i].subtitle,
                          p: p,
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                if (_auth.isAuthenticated) ...[
                  SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final wasGuest = _auth.isGuest;
                        final nav = Navigator.of(context);
                        await _auth.logout();
                        if (!mounted) return;
                        nav.popUntil((route) => route.isFirst);
                        if (nav.context.mounted) {
                          showWillowToast(
                            nav.context,
                            wasGuest
                                ? 'Exited guest mode'
                                : 'Signed out successfully',
                          );
                        }
                      },
                      icon: Icon(
                        Icons.logout_rounded,
                        color: p.scoreTerracotta,
                        size: 20,
                      ),
                      label: Text(
                        _auth.isGuest ? 'Exit Guest Mode' : 'Sign Out',
                        style: TextStyle(
                          color: p.scoreTerracotta,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: p.scoreTerracotta.withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                Center(
                  child: Text(
                    '${AppConfig.appTagline} · v${AppConfig.appVersion}',
                    style: TextStyle(
                      fontSize: 12,
                      color: p.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, int value, WillowPalette p) {
    return Column(
      children: [
        WillowAnimatedCounter(
          value: value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: p.brandGreen,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            color: p.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildSecurityRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required WillowPalette p,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: p.pillLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: p.brandGreen, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: p.textMuted,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
