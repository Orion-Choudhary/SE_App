import 'dart:ui';
import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/willow_controls.dart';
import '../../widgets/willow_ui.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  final int initialTabIndex;

  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.initialTabIndex = 0,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _watermarkCircles = <({
    double? left,
    double? right,
    double? top,
    double? bottom,
    double size,
    bool isSage,
  })>[
    (left: -60, right: null, top: -60, bottom: null, size: 220, isSage: false),
    (left: null, right: -20, top: 0, bottom: null, size: 160, isSage: true),
    (left: -30, right: null, top: null, bottom: 120, size: 140, isSage: false),
    (left: null, right: -40, top: null, bottom: 60, size: 180, isSage: false),
  ];

  late int _activeTabIndex; // 0: Log in, 1: Sign up
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _activeTabIndex = widget.initialTabIndex == 1 ? 1 : 0;
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _switchTab(int index) {
    if (_isLoading || _activeTabIndex == index) return;
    _formKey.currentState?.reset();
    setState(() {
      _activeTabIndex = index;
      _errorMessage = null;
    });
  }

  Future<void> _handleSubmit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final auth = AuthService();
    final res = _activeTabIndex == 0
        ? await auth.login(
            identifier: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
          )
        : await auth.register(
            username: _usernameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
          );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      widget.onLoginSuccess?.call();
    } else {
      setState(
        () => _errorMessage =
            res['error']?.toString() ?? 'Authentication failed.',
      );
    }
  }

  Future<void> _continueAsGuest() async {
    if (_isLoading) return;
    await AuthService().continueAsGuest();
    if (!mounted) return;
    widget.onLoginSuccess?.call();
  }

  void _handleForgotPassword() {
    final p = AppTheme.palette(context);
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      showWillowToast(
        context,
        'Enter your registered email address first.',
        isError: true,
      );
      return;
    }
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.card,
        title: Text(
          'Password Reset',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: p.textPrimary,
          ),
        ),
        content: Text(
          'Self-service email reset is not configured on this local server. Please contact your administrator or register a new account.',
          style: TextStyle(
            fontSize: 13,
            color: p.textMuted,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'OK',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: p.brandGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFieldLabel(String label, WillowPalette p) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.55,
        color: p.brandGreen,
      ),
    );
  }

  InputDecoration _buildFieldDecoration({
    required WillowPalette p,
    required String hintText,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(
        color: p.textMuted.withValues(alpha: 0.65),
        fontSize: 14,
      ),
      prefixIcon: Icon(icon, color: p.brandGreen, size: 20),
      suffixIcon: suffixIcon,
      fillColor: p.card,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fieldTextStyle = TextStyle(color: p.textPrimary, fontSize: 15);

    return Scaffold(
      backgroundColor: p.canvas,
      body: Stack(
        children: [
          for (final bubble in _watermarkCircles)
            Positioned(
              left: bubble.left,
              right: bubble.right,
              top: bubble.top,
              bottom: bubble.bottom,
              child: Container(
                width: bubble.size,
                height: bubble.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bubble.isSage
                      ? p.pillLight.withValues(alpha: isDark ? 0.25 : 0.65)
                      : p.container.withValues(alpha: isDark ? 0.32 : 0.45),
                ),
              ),
            ),
          SafeArea(
            child: ResponsiveFrame(
              maxWidth: 480,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 20,
                ),
                child: Column(
                  children: [
                    const WillowBrandHeader(
                      iconContainerSize: 40,
                      iconSize: 24,
                      fontSize: 36,
                      alignment: MainAxisAlignment.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Welcome to Willow',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                        color: p.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'A little clarity. A healthier everyday.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: p.textMuted,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Liquid Glass Auth Panel (inspired by 21st.dev Liquid Glass Sign-in #43555)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(34),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: WillowCard(
                          color: p.cardGlass,
                          borderRadius: 34,
                          borderColor: p.borderSoft,
                          boxShadow: AppTheme.cardShadow,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 22,
                            vertical: 24,
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                WillowSegmentedTabs(
                                  labels: const ['Log in', 'Sign up'],
                                  selectedIndex: _activeTabIndex,
                                  onChanged: _switchTab,
                                ),
                                const SizedBox(height: 20),

                                if (_errorMessage != null) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.scoreTerracotta
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: p.scoreTerracotta
                                            .withValues(alpha: 0.3),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.error_outline_rounded,
                                          color: p.scoreTerracotta,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            _errorMessage!,
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: p.scoreTerracotta,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: AppTheme.easeOutQuint,
                                  child: _activeTabIndex == 1
                                      ? Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            _buildFieldLabel('USERNAME', p),
                                            const SizedBox(height: 6),
                                            TextFormField(
                                              controller: _usernameCtrl,
                                              textInputAction:
                                                  TextInputAction.next,
                                              style: fieldTextStyle,
                                              decoration:
                                                  _buildFieldDecoration(
                                                p: p,
                                                hintText: 'Your username',
                                                icon:
                                                    Icons.person_outline_rounded,
                                              ),
                                              validator: (val) {
                                                if (_activeTabIndex == 1 &&
                                                    (val == null ||
                                                        val.trim().length <
                                                            2)) {
                                                  return 'Enter a username (min 2 characters)';
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 14),
                                          ],
                                        )
                                      : const SizedBox.shrink(),
                                ),

                                _buildFieldLabel(
                                  _activeTabIndex == 0
                                      ? 'EMAIL OR USERNAME'
                                      : 'EMAIL',
                                  p,
                                ),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  style: fieldTextStyle,
                                  decoration: _buildFieldDecoration(
                                    p: p,
                                    hintText: _activeTabIndex == 0
                                        ? 'you@example.com or username'
                                        : 'you@example.com',
                                    icon: Icons.mail_outline_rounded,
                                  ),
                                  validator: (val) {
                                    final trimmed = val?.trim() ?? '';
                                    if (trimmed.isEmpty) {
                                      return _activeTabIndex == 0
                                          ? 'Please enter your email or username'
                                          : 'Please enter your email';
                                    }
                                    if (_activeTabIndex == 1 &&
                                        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                            .hasMatch(trimmed)) {
                                      return 'Please enter a valid email address';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 14),

                                _buildFieldLabel('PASSWORD', p),
                                const SizedBox(height: 6),
                                TextFormField(
                                  controller: _passwordCtrl,
                                  obscureText: _obscurePassword,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) => _handleSubmit(),
                                  style: fieldTextStyle,
                                  decoration: _buildFieldDecoration(
                                    p: p,
                                    hintText: '••••••••',
                                    icon: Icons.vpn_key_outlined,
                                    suffixIcon: IconButton(
                                      icon: Icon(
                                        _obscurePassword
                                            ? Icons.visibility_off_outlined
                                            : Icons.visibility_outlined,
                                        color: p.textMuted,
                                        size: 20,
                                      ),
                                      onPressed: () {
                                        setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        );
                                      },
                                    ),
                                  ),
                                  validator: (val) {
                                    if (val == null || val.isEmpty) {
                                      return 'Please enter your password';
                                    }
                                    if (_activeTabIndex == 1 &&
                                        val.length < 6) {
                                      return 'Password must be at least 6 characters';
                                    }
                                    return null;
                                  },
                                ),

                                if (_activeTabIndex == 0) ...[
                                  const SizedBox(height: 6),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      onPressed: _isLoading
                                          ? null
                                          : _handleForgotPassword,
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        minimumSize: const Size(48, 36),
                                      ),
                                      child: Text(
                                        'Forgot password?',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: p.brandGreen,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 16),

                                // Primary CTA
                                ElevatedButton(
                                  onPressed: _isLoading ? null : _handleSubmit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: p.actionGreen,
                                    foregroundColor: Colors.white,
                                    minimumSize:
                                        const Size(double.infinity, 54),
                                    shape: const StadiumBorder(),
                                    elevation: 0,
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.5,
                                            valueColor:
                                                AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Flexible(
                                              child: Text(
                                                _activeTabIndex == 0
                                                    ? 'Log in'
                                                    : 'Create account',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            const Icon(
                                              Icons.arrow_forward_rounded,
                                              size: 18,
                                            ),
                                          ],
                                        ),
                                ),
                                const SizedBox(height: 18),

                                Row(
                                  children: [
                                    Expanded(
                                      child: Divider(
                                        color: p.border,
                                        thickness: 1,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      child: Text(
                                        'or continue with',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: p.textMuted,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Divider(
                                        color: p.border,
                                        thickness: 1,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),

                                // Continue as guest
                                OutlinedButton(
                                  onPressed:
                                      _isLoading ? null : _continueAsGuest,
                                  style: OutlinedButton.styleFrom(
                                    backgroundColor: p.card,
                                    foregroundColor: p.brandGreen,
                                    minimumSize:
                                        const Size(double.infinity, 52),
                                    side: BorderSide(
                                      color: p.border,
                                      width: 1.5,
                                    ),
                                    shape: const StadiumBorder(),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.qr_code_scanner_rounded,
                                        size: 20,
                                      ),
                                      SizedBox(width: 9),
                                      Flexible(
                                        child: Text(
                                          'Continue as guest',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Local & AI-assisted food safety insights.\nNot medical advice.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.5,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
