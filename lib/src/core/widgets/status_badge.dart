import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';

/// Semantic status pill for Active, Reserved, Sold, Flagged, Verified, or Pending states.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.showDot = true,
    this.compact = false,
  });

  final String status;
  final bool showDot;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final normalized = status.trim().toLowerCase();
    final (bg, fg, border) = switch (normalized) {
      'active' || 'approved' || 'verified' || 'low' || 'safe' => (
        AppColors.activeBadgeBg,
        AppColors.activeBadgeText,
        AppColors.emeraldBorder,
      ),
      'reserved' || 'featured' || 'pending' || 'medium' => (
        AppColors.reservedBadgeBg,
        AppColors.reservedBadgeText,
        AppColors.amberBorder,
      ),
      'flagged' || 'removed' || 'suspended' || 'high' || 'blocked' => (
        AppColors.errorSurface,
        AppColors.error,
        AppColors.errorBorder,
      ),
      _ => (
        AppColors.soldBadgeBg,
        AppColors.soldBadgeText,
        AppColors.borderStrong,
      ),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            status,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
