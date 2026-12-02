import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Animated radial score gauge inspired by 21st.dev `Progress` (#46712) & `RadialProgress` (#47563).
/// Draws subtle peripheral ticks, a smooth rounded arc, and a rolling `$score/100` label
/// wrapped in `FittedBox` so digits never wrap or overflow on narrow screens.
class WillowScoreRing extends StatelessWidget {
  final int score;
  final double size;
  final double strokeWidth;
  final Color? trackColor;
  final Color? fillColor;
  final Color? textColor;
  final bool showTicks;
  final String? bottomCaption;

  const WillowScoreRing({
    super.key,
    required this.score,
    this.size = 86,
    this.strokeWidth = 5.5,
    this.trackColor,
    this.fillColor,
    this.textColor,
    this.showTicks = true,
    this.bottomCaption,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = score.clamp(0, 100);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final track = trackColor ?? Colors.white.withValues(alpha: 0.22);
    final fill = fillColor ?? Colors.white;
    final ink = textColor ?? Colors.white;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: disableAnim ? clamped.toDouble() : 0.0,
            end: clamped.toDouble(),
          ),
          duration: disableAnim
              ? Duration.zero
              : const Duration(milliseconds: 780),
          curve: AppTheme.easeOutQuint,
          builder: (context, animatedScore, _) {
            final ratio = (animatedScore / 100.0).clamp(0.0, 1.0);
            final displayInt = animatedScore.round();
            return SizedBox(
              width: size,
              height: size,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _RadialScorePainter(
                    progress: ratio,
                    strokeWidth: strokeWidth,
                    trackColor: track,
                    fillColor: fill,
                    showTicks: showTicks,
                  ),
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(strokeWidth + 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: '$displayInt',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              TextSpan(
                                text: '/100',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: ink.withValues(alpha: 0.88),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        if (bottomCaption != null) ...[
          const SizedBox(height: 5),
          Text(
            bottomCaption!,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: ink,
              letterSpacing: 0.55,
            ),
          ),
        ],
      ],
    );
  }
}

class _RadialScorePainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color fillColor;
  final bool showTicks;

  const _RadialScorePainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.fillColor,
    required this.showTicks,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = math.min(size.width, size.height) / 2;

    if (showTicks) {
      const tickCount = 32;
      final tickPaint = Paint()
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < tickCount; i++) {
        final fraction = i / tickCount;
        final angle = -math.pi / 2 + fraction * math.pi * 2;
        final isActive = fraction <= progress && progress > 0;
        tickPaint.color = isActive
            ? fillColor.withValues(alpha: 0.55)
            : trackColor.withValues(alpha: 0.5);
        final innerR = outerRadius - 2.5;
        final outerR = outerRadius;
        canvas.drawLine(
          Offset(
            center.dx + math.cos(angle) * innerR,
            center.dy + math.sin(angle) * innerR,
          ),
          Offset(
            center.dx + math.cos(angle) * outerR,
            center.dy + math.sin(angle) * outerR,
          ),
          tickPaint,
        );
      }
    }

    final ringInset = (showTicks ? 5.5 : 0.0) + strokeWidth / 2;
    final radius = outerRadius - ringInset;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.001) {
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        fillPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RadialScorePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.trackColor != trackColor;
  }
}

/// Slim threshold bar inspired by 21st.dev `Meter` (#38114) for nutrition rows.
class WillowMetricMeter extends StatelessWidget {
  final double ratio; // 0..1
  final Color color;
  final double height;

  const WillowMetricMeter({
    super.key,
    required this.ratio,
    required this.color,
    this.height = 4.5,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final clamped = ratio.clamp(0.06, 1.0);
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return ClipRRect(
      borderRadius: BorderRadius.circular(100),
      child: Container(
        height: height,
        width: double.infinity,
        color: p.container,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(
            begin: disableAnim ? clamped : 0.0,
            end: clamped,
          ),
          duration: disableAnim
              ? Duration.zero
              : const Duration(milliseconds: 580),
          curve: AppTheme.easeOutQuint,
          builder: (context, val, _) {
            return FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: val,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(100),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Segment descriptor for [WillowSegmentedMeter].
class WillowMeterSegment {
  final String label;
  final String? detail;
  final String valueText;
  final double share; // 0..1
  final Color color;

  const WillowMeterSegment({
    required this.label,
    this.detail,
    required this.valueText,
    required this.share,
    required this.color,
  });
}

/// Interactive stacked breakdown meter inspired by 21st.dev `Progress.segments` (#46712).
/// Tapping or hovering a legend row highlights its bar segment and dims inactive rows.
class WillowSegmentedMeter extends StatefulWidget {
  final List<WillowMeterSegment> segments;
  final double thickness;

  const WillowSegmentedMeter({
    super.key,
    required this.segments,
    this.thickness = 12,
  });

  @override
  State<WillowSegmentedMeter> createState() => _WillowSegmentedMeterState();
}

class _WillowSegmentedMeterState extends State<WillowSegmentedMeter> {
  int? _highlightedIndex;

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: Container(
            height: widget.thickness,
            color: p.container,
            child: Row(
              children: [
                for (var i = 0; i < widget.segments.length; i++)
                  if (widget.segments[i].share > 0)
                    Expanded(
                      flex: math.max(
                        1,
                        (widget.segments[i].share * 100).round(),
                      ),
                      child: MouseRegion(
                        onEnter: (_) => setState(() => _highlightedIndex = i),
                        onExit: (_) => setState(() => _highlightedIndex = null),
                        child: GestureDetector(
                          onTap: () => setState(
                            () => _highlightedIndex =
                                _highlightedIndex == i ? null : i,
                          ),
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 160),
                            opacity: _highlightedIndex == null ||
                                    _highlightedIndex == i
                                ? 1.0
                                : 0.28,
                            child: Container(
                              margin: EdgeInsets.only(
                                right: i < widget.segments.length - 1 ? 2 : 0,
                              ),
                              color: widget.segments[i].color,
                            ),
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < widget.segments.length; i++) ...[
          MouseRegion(
            onEnter: (_) => setState(() => _highlightedIndex = i),
            onExit: (_) => setState(() => _highlightedIndex = null),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(
                () => _highlightedIndex = _highlightedIndex == i ? null : i,
              ),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 160),
                opacity:
                    _highlightedIndex == null || _highlightedIndex == i
                        ? 1.0
                        : 0.42,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 7,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: widget.segments[i].color,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.segments[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: p.textPrimary,
                              ),
                            ),
                            if (widget.segments[i].detail != null)
                              Text(
                                widget.segments[i].detail!,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: p.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.segments[i].valueText,
                        style: AppTheme.tabularStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: widget.segments[i].color,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (i < widget.segments.length - 1) const SizedBox(height: 2),
        ],
      ],
    );
  }
}

/// Step item for [WillowStepPipeline].
class WillowPipelineStep {
  final String label;
  final String? detail;

  const WillowPipelineStep({required this.label, this.detail});
}

/// Adaptive stepped progress rail inspired by 21st.dev `Progress.steps` (#46712).
/// Uses horizontal columns when width permits (`>= total * 120px`), else vertical layout.
class WillowStepPipeline extends StatelessWidget {
  final List<WillowPipelineStep> steps;
  final int currentStep; // 0-based index of active step; >= steps.length = done
  final Color? activeColor;
  final Color? surfaceColor;
  final Color? textColor;
  final Color? mutedColor;

  const WillowStepPipeline({
    super.key,
    required this.steps,
    required this.currentStep,
    this.activeColor,
    this.surfaceColor,
    this.textColor,
    this.mutedColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final accent = activeColor ?? p.actionGreen;
    final bg = surfaceColor ?? p.card;
    final ink = textColor ?? p.textPrimary;
    final muted = mutedColor ?? p.textMuted;

    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontal = constraints.maxWidth >= steps.length * 120;
        if (horizontal) {
          return _buildHorizontal(accent, bg, ink, muted);
        }
        return _buildVertical(accent, bg, ink, muted);
      },
    );
  }

  Widget _buildHorizontal(Color accent, Color bg, Color ink, Color muted) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++)
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: i == 0
                          ? const SizedBox.shrink()
                          : Container(
                              height: 2,
                              color: i <= currentStep
                                  ? accent
                                  : muted.withValues(alpha: 0.25),
                            ),
                    ),
                    _StepNode(
                      index: i,
                      currentStep: currentStep,
                      accent: accent,
                      bg: bg,
                      ink: ink,
                      muted: muted,
                    ),
                    Expanded(
                      child: i == steps.length - 1
                          ? const SizedBox.shrink()
                          : Container(
                              height: 2,
                              color: i < currentStep
                                  ? accent
                                  : muted.withValues(alpha: 0.25),
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  steps[i].label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: i <= currentStep
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: i <= currentStep ? ink : muted,
                  ),
                ),
                if (steps[i].detail != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    steps[i].detail!,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10, color: muted),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildVertical(Color accent, Color bg, Color ink, Color muted) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    _StepNode(
                      index: i,
                      currentStep: currentStep,
                      accent: accent,
                      bg: bg,
                      ink: ink,
                      muted: muted,
                    ),
                    if (i < steps.length - 1)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: i < currentStep
                              ? accent
                              : muted.withValues(alpha: 0.25),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 3,
                      bottom: i < steps.length - 1 ? 14 : 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          steps[i].label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: i <= currentStep
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: i <= currentStep ? ink : muted,
                          ),
                        ),
                        if (steps[i].detail != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            steps[i].detail!,
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _StepNode extends StatelessWidget {
  final int index;
  final int currentStep;
  final Color accent;
  final Color bg;
  final Color ink;
  final Color muted;

  const _StepNode({
    required this.index,
    required this.currentStep,
    required this.accent,
    required this.bg,
    required this.ink,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = index < currentStep;
    final isActive = index == currentStep;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: AppTheme.easeOutQuint,
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDone ? accent : bg,
        border: Border.all(
          color: isDone || isActive ? accent : muted.withValues(alpha: 0.35),
          width: isActive ? 2 : 1.5,
        ),
      ),
      child: isDone
          ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
          : isActive
              ? SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                )
              : Text(
                  '${index + 1}',
                  style: AppTheme.tabularStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: muted,
                  ),
                ),
    );
  }
}
