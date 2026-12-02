import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'scan_screen.dart';
import 'history_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  static const _destinations = <({IconData icon, String label})>[
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.qr_code_scanner_rounded, label: 'Scan'),
    (icon: Icons.access_time_rounded, label: 'History'),
  ];

  int _currentIndex = 0;

  void _onTabSelected(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: p.canvas,
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            onGoToScan: () => _onTabSelected(1),
            onGoToHistory: () => _onTabSelected(2),
          ),
          ScanScreen(
            isActive: _currentIndex == 1,
            onBackToHome: () => _onTabSelected(0),
          ),
          const HistoryScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border, width: 1)),
          boxShadow: p.subtleShadow,
        ),
        child: SafeArea(
          top: false,
          child: ResponsiveFrame(
            shrinkWrapHeight: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final slotWidth =
                      constraints.maxWidth / _destinations.length;
                  return SizedBox(
                    height: 54,
                    child: Stack(
                      children: [
                        // Gliding botanical dock indicator (21st.dev Floating Dock / Expandable Tabs)
                        AnimatedPositioned(
                          duration: disableAnim
                              ? Duration.zero
                              : const Duration(milliseconds: 260),
                          curve: AppTheme.easeOutQuint,
                          left: _currentIndex * slotWidth + 6,
                          top: 2,
                          bottom: 2,
                          width: slotWidth - 12,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: p.pillLight,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: p.brandGreen.withValues(alpha: 0.16),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < _destinations.length; i++)
                              _buildNavItem(
                                index: i,
                                icon: _destinations[i].icon,
                                label: _destinations[i].label,
                                p: p,
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required String label,
    required WillowPalette p,
  }) {
    final isActive = _currentIndex == index;
    return Expanded(
      child: InkWell(
        onTap: () => _onTabSelected(index),
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: isActive ? 1.06 : 1.0,
              duration: const Duration(milliseconds: 180),
              curve: AppTheme.easeOutQuint,
              child: Icon(
                icon,
                size: 21,
                color: isActive ? p.brandGreen : p.textMuted,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: isActive ? p.brandGreen : p.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
