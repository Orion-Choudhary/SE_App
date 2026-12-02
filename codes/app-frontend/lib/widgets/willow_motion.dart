import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Animated numeric KPI counter inspired by 21st.dev `NumberTicker` & `Progress Roll`.
/// Uses tabular numerals so digits never jitter horizontally while counting.
class WillowAnimatedCounter extends StatelessWidget {
  final int value;
  final String prefix;
  final String suffix;
  final TextStyle style;
  final Duration duration;
  final TextAlign? textAlign;
  final int? maxLines;

  const WillowAnimatedCounter({
    super.key,
    required this.value,
    required this.style,
    this.prefix = '',
    this.suffix = '',
    this.duration = const Duration(milliseconds: 650),
    this.textAlign,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    final effectiveStyle = style.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    if (disabled) {
      return Text(
        '$prefix$value$suffix',
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: effectiveStyle,
      );
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: AppTheme.easeOutQuint,
      builder: (context, current, _) {
        return Text(
          '$prefix${current.round()}$suffix',
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: TextOverflow.ellipsis,
          style: effectiveStyle,
        );
      },
    );
  }
}

/// Inspired by 21st.dev `ThinkingTool` (#12363): renders an animated gradient sweep
/// across reasoning status text while loading, then settles cleanly with optional details.
class WillowThinkingShimmer extends StatefulWidget {
  final String label;
  final bool isThinking;
  final String? reasoningText;
  final Color? baseColor;
  final Color? highlightColor;

  const WillowThinkingShimmer({
    super.key,
    required this.label,
    this.isThinking = true,
    this.reasoningText,
    this.baseColor,
    this.highlightColor,
  });

  @override
  State<WillowThinkingShimmer> createState() => _WillowThinkingShimmerState();
}

class _WillowThinkingShimmerState extends State<WillowThinkingShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    );
    if (widget.isThinking) {
      _ctrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant WillowThinkingShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isThinking && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.isThinking && _ctrl.isAnimating) {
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
    final canExpand = (widget.reasoningText ?? '').trim().isNotEmpty;
    final base = widget.baseColor ?? p.textMuted;
    final highlight = widget.highlightColor ?? p.brandGreen;

    final titleWidget = widget.isThinking && !disableAnim
        ? RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (context, child) {
                final slide = _ctrl.value * 2.0 - 0.5;
                return ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) {
                    return LinearGradient(
                      begin: Alignment(slide - 0.6, 0),
                      end: Alignment(slide + 0.6, 0),
                      colors: [base, highlight, base],
                      stops: const [0.0, 0.5, 1.0],
                    ).createShader(bounds);
                  },
                  child: child,
                );
              },
              child: Text(
                widget.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: highlight,
                ),
              ),
            ),
          )
        : Text(
            widget.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: widget.isThinking ? highlight : p.textMuted,
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: canExpand ? () => setState(() => _expanded = !_expanded) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: titleWidget),
                if (canExpand) ...[
                  const SizedBox(width: 4),
                  AnimatedRotation(
                    turns: _expanded ? 0.25 : 0.0,
                    duration: const Duration(milliseconds: 160),
                    curve: AppTheme.easeOutQuint,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 16,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        if (canExpand)
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                widget.reasoningText!,
                style: TextStyle(
                  fontSize: 12.5,
                  color: p.textMuted,
                  height: 1.5,
                ),
              ),
            ),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 220),
            sizeCurve: AppTheme.easeOutQuint,
          ),
      ],
    );
  }
}

/// Inspired by 21st.dev `BorderBeam` (#1268) & `ShineBorder` (#18018):
/// paints an animated light sweep cleanly around a rounded surface border.
class WillowBorderBeam extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final double borderRadius;
  final double strokeWidth;
  final Color? beamColor;
  final Duration duration;

  const WillowBorderBeam({
    super.key,
    required this.child,
    this.enabled = true,
    this.borderRadius = 24,
    this.strokeWidth = 2.0,
    this.beamColor,
    this.duration = const Duration(milliseconds: 2600),
  });

  @override
  State<WillowBorderBeam> createState() => _WillowBorderBeamState();
}

class _WillowBorderBeamState extends State<WillowBorderBeam>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    if (widget.enabled) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant WillowBorderBeam oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.enabled && _ctrl.isAnimating) {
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
    if (!widget.enabled || disableAnim) {
      return widget.child;
    }

    final color = widget.beamColor ?? p.actionGreen;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          return CustomPaint(
            foregroundPainter: _BorderBeamPainter(
              progress: _ctrl.value,
              radius: widget.borderRadius,
              strokeWidth: widget.strokeWidth,
              color: color,
            ),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _BorderBeamPainter extends CustomPainter {
  final double progress;
  final double radius;
  final double strokeWidth;
  final Color color;

  const _BorderBeamPainter({
    required this.progress,
    required this.radius,
    required this.strokeWidth,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi * 2,
        colors: [
          Colors.transparent,
          color.withValues(alpha: 0.15),
          color.withValues(alpha: 0.9),
          color.withValues(alpha: 0.15),
          Colors.transparent,
        ],
        stops: const [0.0, 0.12, 0.22, 0.32, 0.48],
        transform: GradientRotation(progress * math.pi * 2),
      ).createShader(rect);
    canvas.drawRRect(rrect, paint);
  }

  @override
  bool shouldRepaint(covariant _BorderBeamPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.radius != radius;
  }
}

/// Pulsing placeholder skeleton box inspired by 21st.dev `SkeletonSwap` (#23557).
class WillowSkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const WillowSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 10,
  });

  @override
  State<WillowSkeletonBox> createState() => _WillowSkeletonBoxState();
}

class _WillowSkeletonBoxState extends State<WillowSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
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

    if (disableAnim) {
      return Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: p.container,
          borderRadius: BorderRadius.circular(widget.borderRadius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final tint = Color.lerp(
          p.container,
          p.border.withValues(alpha: 0.55),
          _ctrl.value,
        )!;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: tint,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Multi-line skeleton group for AI & Alternatives loading placeholders.
class WillowSkeletonGroup extends StatelessWidget {
  final int lines;

  const WillowSkeletonGroup({super.key, this.lines = 3});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < lines; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final factor = i == lines - 1 ? 0.65 : (i.isEven ? 1.0 : 0.88);
              return WillowSkeletonBox(
                width: constraints.maxWidth * factor,
                height: 12,
                borderRadius: 6,
              );
            },
          ),
        ],
      ],
    );
  }
}

/// Tactile hover/press micro-scale wrapper for cards & interactive tiles.
class WillowPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius? borderRadius;

  const WillowPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius,
  });

  @override
  State<WillowPressScale> createState() => _WillowPressScaleState();
}

class _WillowPressScaleState extends State<WillowPressScale> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final scale = disableAnim ? 1.0 : (_pressed ? 0.985 : (_hovered ? 1.005 : 1.0));

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTapDown: widget.onTap != null
            ? (_) => setState(() => _pressed = true)
            : null,
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 140),
          curve: AppTheme.easeOutQuint,
          child: widget.child,
        ),
      ),
    );
  }
}
