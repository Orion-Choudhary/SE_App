import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Sliding-thumb segmented control inspired by 21st.dev `SegmentedTabs` (#47859).
class WillowSegmentedTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final double height;

  const WillowSegmentedTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.height = 46,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final count = labels.length;
    final clampedIndex = selectedIndex.clamp(0, count - 1);

    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.container,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: p.border, width: 1),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final pillWidth = constraints.maxWidth / count;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: disableAnim
                    ? Duration.zero
                    : const Duration(milliseconds: 240),
                curve: AppTheme.easeOutQuint,
                left: clampedIndex * pillWidth,
                top: 0,
                bottom: 0,
                width: pillWidth,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: p.actionGreen,
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: p.subtleShadow,
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < count; i++)
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(100),
                        onTap: () => onChanged(i),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 180),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: i == clampedIndex
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: i == clampedIndex
                                    ? Colors.white
                                    : p.brandGreen,
                              ),
                              child: Text(
                                labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Smooth expandable card inspired by 21st.dev `ProximityAccordion` (#31839)
/// and `ExpandableCard` (#35717), replacing stock `ExpansionTile`.
class WillowAccordionCard extends StatefulWidget {
  final Widget leading;
  final Widget title;
  final Widget? subtitle;
  final Widget content;
  final Color? borderColor;
  final bool initiallyExpanded;

  const WillowAccordionCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    required this.content,
    this.borderColor,
    this.initiallyExpanded = false,
  });

  @override
  State<WillowAccordionCard> createState() => _WillowAccordionCardState();
}

class _WillowAccordionCardState extends State<WillowAccordionCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final baseBorder = widget.borderColor ?? p.border;

    return AnimatedContainer(
      duration: disableAnim
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: AppTheme.easeOutQuint,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _expanded
              ? baseBorder.withValues(alpha: 0.95)
              : baseBorder.withValues(alpha: 0.65),
          width: _expanded ? 1.4 : 1.0,
        ),
        boxShadow: p.subtleShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  widget.leading,
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        widget.title,
                        if (widget.subtitle != null) ...[
                          const SizedBox(height: 4),
                          widget.subtitle!,
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0.0,
                    duration: disableAnim
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: AppTheme.easeOutQuint,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: p.textMuted,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: widget.content,
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: disableAnim
                ? Duration.zero
                : const Duration(milliseconds: 220),
            sizeCurve: AppTheme.easeOutQuint,
          ),
        ],
      ),
    );
  }
}

/// Selectable filter chip with optional count badge (`RoleFilterChips` #22213 & `ChipFilter` #44978).
class WillowFilterChip extends StatelessWidget {
  final String label;
  final int? count;
  final bool isSelected;
  final VoidCallback onTap;
  final bool subtleVariant;

  const WillowFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.count,
    this.subtleVariant = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    final Color bg;
    final Color fg;
    final Color border;
    if (subtleVariant) {
      bg = isSelected ? p.pillLight : p.card;
      fg = isSelected ? p.pillText : p.textMuted;
      border = isSelected ? p.brandGreen : p.border;
    } else {
      bg = isSelected ? p.actionGreen : p.card;
      fg = isSelected ? Colors.white : p.textMuted;
      border = isSelected ? p.actionGreen : p.border;
    }

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        borderRadius: BorderRadius.circular(100),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: AppTheme.easeOutQuint,
          padding: EdgeInsets.symmetric(
            horizontal: subtleVariant ? 12 : 14,
            vertical: subtleVariant ? 6 : 7,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: subtleVariant ? 11.5 : 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? (subtleVariant
                            ? p.brandGreen.withValues(alpha: 0.14)
                            : Colors.white.withValues(alpha: 0.22))
                        : p.container,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '$count',
                    style: AppTheme.tabularStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? fg : p.textMuted,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Live status pill with pulsing botanical indicator dot (`Status` #25393).
class WillowStatusPill extends StatefulWidget {
  final String label;
  final IconData? icon;
  final bool pulse;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const WillowStatusPill({
    super.key,
    required this.label,
    this.icon,
    this.pulse = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  State<WillowStatusPill> createState() => _WillowStatusPillState();
}

class _WillowStatusPillState extends State<WillowStatusPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.pulse) _ctrl.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant WillowStatusPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pulse && !_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    } else if (!widget.pulse && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final bg = widget.backgroundColor ?? p.pillLight;
    final fg = widget.foregroundColor ?? p.pillText;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.pulse) ...[
            if (!disableAnim)
              AnimatedBuilder(
                animation: _ctrl,
                builder: (context, _) => Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: fg.withValues(alpha: 0.45 + _ctrl.value * 0.55),
                  ),
                ),
              )
            else
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(shape: BoxShape.circle, color: fg),
              ),
            const SizedBox(width: 5),
          ] else if (widget.icon != null) ...[
            Icon(widget.icon, size: 11, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            widget.label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Inspired by 21st.dev `AdaptiveSheet` (#43699): bottom sheet on mobile (`< 600dp`),
/// centered rounded modal dialog on desktop/web (`>= 600dp`).
Future<T?> showWillowAdaptiveSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double maxDialogWidth = 500,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final p = AppTheme.palette(context);

  if (width >= 600) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: p.border),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxDialogWidth, maxHeight: 620),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: builder(ctx),
          ),
        ),
      ),
    );
  }

  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: p.card,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            builder(ctx),
          ],
        ),
      ),
    ),
  );
}

/// Query-echoing empty state inspired by 21st.dev `SearchEmptyState` (#29989)
/// & `EmptyStateKit` (#27024), offering actionable recovery chips.
class WillowSearchEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const WillowSearchEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
        boxShadow: p.subtleShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: p.pillLight,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 26, color: p.brandGreen),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: p.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: p.textMuted,
              height: 1.45,
            ),
          ),
          if (actionLabel != null || secondaryLabel != null) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (actionLabel != null && onAction != null)
                  ElevatedButton(
                    onPressed: onAction,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.actionGreen,
                      foregroundColor: Colors.white,
                      shape: const StadiumBorder(),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 11,
                      ),
                    ),
                    child: Text(
                      actionLabel!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                if (secondaryLabel != null && onSecondary != null)
                  OutlinedButton(
                    onPressed: onSecondary,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.brandGreen,
                      side: BorderSide(color: p.border),
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                    ),
                    child: Text(
                      secondaryLabel!,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

OverlayEntry? _activeWillowToast;

/// Floating botanical toast pill inspired by 21st.dev `AnimatedToast` (#28245).
/// Safely falls back to `ScaffoldMessenger` if no root Overlay is available.
void showWillowToast(
  BuildContext context,
  String message, {
  bool isError = false,
  IconData? icon,
  Duration duration = const Duration(milliseconds: 2200),
}) {
  final overlay = Overlay.maybeOf(context);
  final p = AppTheme.palette(context);

  if (overlay == null) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger?.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? p.scoreTerracotta : p.brandGreen,
        duration: duration,
      ),
    );
    return;
  }

  _activeWillowToast?.remove();
  _activeWillowToast = null;

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _WillowToastBanner(
      message: message,
      isError: isError,
      icon: icon ??
          (isError
              ? Icons.error_outline_rounded
              : Icons.check_circle_outline_rounded),
      duration: duration,
      onDismissed: () {
        if (_activeWillowToast == entry) {
          _activeWillowToast = null;
        }
        entry.remove();
      },
    ),
  );
  _activeWillowToast = entry;
  overlay.insert(entry);
}

class _WillowToastBanner extends StatefulWidget {
  final String message;
  final bool isError;
  final IconData icon;
  final Duration duration;
  final VoidCallback onDismissed;

  const _WillowToastBanner({
    required this.message,
    required this.isError,
    required this.icon,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_WillowToastBanner> createState() => _WillowToastBannerState();
}

class _WillowToastBannerState extends State<_WillowToastBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    )..forward();
    _timer = Timer(widget.duration, _dismiss);
  }

  Future<void> _dismiss() async {
    _timer?.cancel();
    if (!mounted) return;
    await _ctrl.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final accent = widget.isError ? p.scoreTerracotta : p.brandGreen;

    return Positioned(
      left: 20,
      right: 20,
      bottom: MediaQuery.paddingOf(context).bottom + 24,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.35),
                end: Offset.zero,
              ).animate(
                CurvedAnimation(parent: _ctrl, curve: AppTheme.easeOutQuint),
              ),
              child: FadeTransition(
                opacity: _ctrl,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(100),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.4),
                        width: 1.2,
                      ),
                      boxShadow: p.cardShadow,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(widget.icon, size: 18, color: accent),
                        const SizedBox(width: 9),
                        Flexible(
                          child: Text(
                            widget.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: p.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
