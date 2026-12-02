import 'package:flutter/material.dart';
import '../model/scan_model.dart';
import '../theme/app_theme.dart';
import 'willow_motion.dart';

/// Botanical Willow leaf emblem + wordmark shared across screens.
class WillowBrandHeader extends StatelessWidget {
  final double iconContainerSize;
  final double iconSize;
  final double fontSize;
  final MainAxisAlignment alignment;

  const WillowBrandHeader({
    super.key,
    this.iconContainerSize = 36,
    this.iconSize = 20,
    this.fontSize = 26,
    this.alignment = MainAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Row(
      mainAxisAlignment: alignment,
      mainAxisSize:
          alignment == MainAxisAlignment.center ? MainAxisSize.min : MainAxisSize.max,
      children: [
        Container(
          width: iconContainerSize,
          height: iconContainerSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: p.actionGreen,
            shape: BoxShape.circle,
            boxShadow: p.subtleShadow,
          ),
          child: Icon(
            Icons.eco_rounded,
            color: Colors.white,
            size: iconSize,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'willow',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
              color: p.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared score badge pill (`score/100`) with tabular digits.
class WillowScorePill extends StatelessWidget {
  final int score;
  final double fontSize;
  final EdgeInsetsGeometry padding;

  const WillowScorePill({
    super.key,
    required this.score,
    this.fontSize = 11,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.scoreColor(score),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        '$score/100',
        style: AppTheme.tabularStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Shared scan history list card used by both Home and History screens.
class WillowScanHistoryCard extends StatelessWidget {
  final ScanHistoryItem item;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final bool showFavoriteIcon;

  const WillowScanHistoryCard({
    super.key,
    required this.item,
    required this.onTap,
    this.backgroundColor,
    this.showFavoriteIcon = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return WillowPressScale(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor ?? p.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: p.border, width: 1),
          boxShadow: p.subtleShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 68,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.container,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.inventory_2_outlined,
                color: p.brandGreen,
                size: 26,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.productName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${item.category} · ${item.timeAgo}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      WillowScorePill(score: item.riskScore),
                      if (showFavoriteIcon && item.isFavorite) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.bookmark_rounded,
                          size: 16,
                          color: p.brandGreen,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.container,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: p.brandGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared Willow brand promise & disclaimer footer.
class WillowFooterNotice extends StatelessWidget {
  final bool showBrandPromise;
  final bool showMedicalDisclaimer;

  const WillowFooterNotice({
    super.key,
    this.showBrandPromise = true,
    this.showMedicalDisclaimer = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Column(
      children: [
        if (showBrandPromise)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.brandGreen,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.eco_rounded,
                  color: Colors.white,
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'willow · more clarity, less guesswork.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.brandGreen,
                  ),
                ),
              ),
            ],
          ),
        if (showBrandPromise && showMedicalDisclaimer)
          const SizedBox(height: 8),
        if (showMedicalDisclaimer)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: p.textMuted,
                size: 12,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  'AI-assisted food safety analysis · Not medical advice.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: p.textMuted,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

/// Consistent inline error card with a retry action.
class WillowErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const WillowErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.scoreTerracottaSoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: p.scoreTerracotta.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: p.scoreTerracotta,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: Icon(Icons.refresh_rounded, size: 18, color: p.brandGreen),
            label: Text(
              'Retry',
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
}

/// Standard Willow rounded surface card container.
class WillowCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final double borderRadius;
  final Color? borderColor;
  final double borderWidth;
  final List<BoxShadow>? boxShadow;

  const WillowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.borderRadius = 24,
    this.borderColor,
    this.borderWidth = 1.0,
    this.boxShadow = AppTheme.subtleShadow,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final resolvedShadow = boxShadow == AppTheme.subtleShadow
        ? p.subtleShadow
        : (boxShadow == AppTheme.cardShadow ? p.cardShadow : boxShadow);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.card,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: borderColor ?? p.border,
          width: borderWidth,
        ),
        boxShadow: resolvedShadow,
      ),
      child: child,
    );
  }
}

/// Circular icon button used in Willow headers and camera overlays.
class WillowCircleIconButton extends StatelessWidget {
  final VoidCallback? onTap;
  final Widget child;
  final double size;
  final Color? backgroundColor;
  final List<BoxShadow>? boxShadow;
  final BoxBorder? border;

  const WillowCircleIconButton({
    super.key,
    required this.onTap,
    required this.child,
    this.size = 36,
    this.backgroundColor,
    this.boxShadow = AppTheme.subtleShadow,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppTheme.palette(context);
    final resolvedShadow =
        boxShadow == AppTheme.subtleShadow ? p.subtleShadow : boxShadow;

    return Material(
      color: backgroundColor ?? p.card,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: border,
            boxShadow: resolvedShadow,
          ),
          child: child,
        ),
      ),
    );
  }
}
