import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';
import 'package:campus_kart/src/core/theme/app_theme.dart';
import 'package:campus_kart/src/core/utils/formatters.dart';

/// Displays an INR price using tabular figures for clean vertical alignment.
class PriceText extends StatelessWidget {
  const PriceText({
    super.key,
    required this.amount,
    this.fontSize = 16,
    this.fontWeight = FontWeight.w700,
    this.color = AppColors.textPrimary,
    this.allowFree = false,
    this.showDecimals = false,
    this.strikethrough = false,
    this.suffix,
  });

  final num amount;
  final double fontSize;
  final FontWeight fontWeight;
  final Color color;
  final bool allowFree;
  final bool showDecimals;
  final bool strikethrough;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final formatted = allowFree && amount <= 0
        ? AppFormatters.inrOrFree(amount)
        : AppFormatters.inr(amount, showDecimals: showDecimals);

    final style =
        AppTheme.tabularPriceStyle(
          fontSize: fontSize,
          fontWeight: fontWeight,
          color: color,
        ).copyWith(
          decoration: strikethrough ? TextDecoration.lineThrough : null,
          decorationColor: color,
        );

    if (suffix == null || suffix!.isEmpty) {
      return Text(formatted, style: style, maxLines: 1);
    }

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: formatted, style: style),
          TextSpan(
            text: ' $suffix',
            style: TextStyle(
              fontSize: (fontSize * 0.72).clamp(11.0, 14.0),
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
