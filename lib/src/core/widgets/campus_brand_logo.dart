import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/constants/app_strings.dart';

/// Displays the CampusKart geometric brand mark and optional wordmark lockup.
class CampusBrandLogo extends StatelessWidget {
  const CampusBrandLogo({
    super.key,
    this.size = 36,
    this.showWordmark = true,
    this.subtitle,
    this.onDark = false,
    this.wordmarkSize = 18,
  });

  final double size;
  final bool showWordmark;
  final String? subtitle;
  final bool onDark;
  final double wordmarkSize;

  @override
  Widget build(BuildContext context) {
    final asset = onDark ? AppStrings.logoMarkAsset : AppStrings.logoLightAsset;
    final radius = size * 0.24;

    final mark = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onDark ? AppColors.navyElevated : AppColors.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: onDark ? AppColors.navyLight : AppColors.border,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Center(
          child: Icon(
            Icons.shopping_bag_outlined,
            size: size * 0.56,
            color: onDark ? Colors.white : AppColors.primaryDark,
          ),
        ),
      ),
    );

    if (!showWordmark) return mark;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Campus',
                    style: TextStyle(
                      fontSize: wordmarkSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.1,
                      color: onDark ? Colors.white : AppColors.ink,
                    ),
                  ),
                  TextSpan(
                    text: 'Kart',
                    style: TextStyle(
                      fontSize: wordmarkSize,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.1,
                      color: onDark
                          ? AppColors.primaryLight
                          : AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
            ),
            if (subtitle != null && subtitle!.isNotEmpty) ...[
              const SizedBox(height: 1),
              Text(
                subtitle!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                  color: onDark ? AppColors.textHint : AppColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
