import 'package:flutter/material.dart';
import 'package:campus_kart/src/core/constants/app_colors.dart';

enum AppButtonVariant { primary, secondary, outline, ghost, danger }

enum AppButtonSize { small, medium, large }

/// Standardized flat button primitive with consistent sizing and crisp borders.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.medium,
    this.icon,
    this.isLoading = false,
    this.isExpanded = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool isLoading;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;
    final height = switch (size) {
      AppButtonSize.small => 36.0,
      AppButtonSize.medium => 44.0,
      AppButtonSize.large => 48.0,
    };
    final fontSize = switch (size) {
      AppButtonSize.small => 13.0,
      AppButtonSize.medium => 14.0,
      AppButtonSize.large => 15.0,
    };
    final horizontalPadding = switch (size) {
      AppButtonSize.small => 12.0,
      AppButtonSize.medium => 18.0,
      AppButtonSize.large => 22.0,
    };

    final (bg, fg, borderColor) = switch (variant) {
      AppButtonVariant.primary => (
        AppColors.primary,
        Colors.white,
        AppColors.primary,
      ),
      AppButtonVariant.secondary => (
        AppColors.navy,
        Colors.white,
        AppColors.navy,
      ),
      AppButtonVariant.outline => (
        AppColors.surface,
        AppColors.textPrimary,
        AppColors.borderStrong,
      ),
      AppButtonVariant.ghost => (
        Colors.transparent,
        AppColors.primaryDark,
        Colors.transparent,
      ),
      AppButtonVariant.danger => (
        AppColors.error,
        Colors.white,
        AppColors.error,
      ),
    };

    final style = ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return variant == AppButtonVariant.ghost
              ? Colors.transparent
              : AppColors.surfaceMuted;
        }
        return bg;
      }),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return AppColors.textHint;
        }
        return fg;
      }),
      elevation: const WidgetStatePropertyAll(0),
      shadowColor: const WidgetStatePropertyAll(Colors.transparent),
      minimumSize: WidgetStatePropertyAll(
        Size(isExpanded ? double.infinity : 0, height),
      ),
      padding: WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: horizontalPadding),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(
            color:
                effectiveOnPressed == null && variant != AppButtonVariant.ghost
                ? AppColors.border
                : borderColor,
            width: 1,
          ),
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
      ),
    );

    final child = Row(
      mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(fg),
            ),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: fontSize + 3),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );

    return TextButton(
      onPressed: effectiveOnPressed,
      style: style,
      child: child,
    );
  }
}
