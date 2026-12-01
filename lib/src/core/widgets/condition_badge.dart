import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';

/// Compact 1px-bordered badge displaying item condition (New, Like New, Good, Fair).
class ConditionBadge extends StatelessWidget {
  const ConditionBadge({
    super.key,
    required this.condition,
    this.compact = false,
  });

  final String condition;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final normalized = condition.trim().toLowerCase();
    final (bg, fg, border) = switch (normalized) {
      'new' || 'newitem' => (
        AppColors.newBadgeBg,
        AppColors.newBadgeText,
        AppColors.emeraldBorder,
      ),
      'like new' || 'likenew' => (
        AppColors.likeNewBadgeBg,
        AppColors.likeNewBadgeText,
        AppColors.primaryBorder,
      ),
      'fair' => (
        AppColors.fairBadgeBg,
        AppColors.fairBadgeText,
        AppColors.amberBorder,
      ),
      _ => (AppColors.usedBadgeBg, AppColors.usedBadgeText, AppColors.border),
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: border, width: 1),
      ),
      child: Text(
        condition,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: compact ? 11 : 12,
          fontWeight: FontWeight.w600,
          height: 1.1,
          color: fg,
        ),
      ),
    );
  }
}
