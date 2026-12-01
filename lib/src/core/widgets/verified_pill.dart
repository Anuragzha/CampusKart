import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/constants/app_strings.dart';

/// Emerald verification pill for BUEST-verified student profiles and meetup spots.
class VerifiedPill extends StatelessWidget {
  const VerifiedPill({
    super.key,
    this.label = AppStrings.campusBadge,
    this.compact = false,
    this.onDark = false,
  });

  final String label;
  final bool compact;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final bg = onDark ? AppColors.navyElevated : AppColors.emeraldSurface;
    final border = onDark ? AppColors.navyLight : AppColors.emeraldBorder;
    final fg = onDark ? const Color(0xFF34D399) : AppColors.emerald;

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
          Icon(Icons.verified_rounded, size: compact ? 12 : 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
              color: onDark ? Colors.white : fg,
            ),
          ),
        ],
      ),
    );
  }
}
