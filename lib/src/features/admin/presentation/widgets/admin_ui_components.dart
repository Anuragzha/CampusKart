import 'package:flutter/material.dart';

/// Crisp Enterprise Zinc & Deep Teal Admin Console palette & formatting helpers.
abstract final class AdminPalette {
  static const Color sidebarBg = Color(0xFFFFFFFF);
  static const Color sidebarSurface = Color(0xFFF0FDFA);
  static const Color sidebarBorder = Color(0xFF99F6E4);
  static const Color sidebarText = Color(0xFF3F3F46);
  static const Color sidebarMuted = Color(0xFF71717A);

  static const Color canvas = Color(0xFFF6F7F9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF4F4F5);
  static const Color border = Color(0xFFE4E4E7);
  static const Color borderStrong = Color(0xFFD4D4D8);

  static const Color ink = Color(0xFF18181B);
  static const Color textSecondary = Color(0xFF52525B);
  static const Color textMuted = Color(0xFF71717A);

  static const Color accent = Color(0xFF0F766E);
  static const Color accentDark = Color(0xFF115E59);
  static const Color accentSurface = Color(0xFFF0FDFA);

  static const Color emerald = Color(0xFF059669);
  static const Color emeraldBg = Color(0xFFECFDF5);
  static const Color amber = Color(0xFFD97706);
  static const Color amberBg = Color(0xFFFFFBEB);
  static const Color crimson = Color(0xFFDC2626);
  static const Color crimsonBg = Color(0xFFFEF2F2);
}

/// Formats a numeric amount in Indian Rupee grouping (e.g., ₹2,84,650).
String formatInr(num amount) {
  final isNegative = amount < 0;
  final rounded = amount.abs().round();
  final digits = rounded.toString();

  if (digits.length <= 3) {
    return '${isNegative ? '-' : ''}₹$digits';
  }

  final lastThree = digits.substring(digits.length - 3);
  var remaining = digits.substring(0, digits.length - 3);
  final parts = <String>[];

  while (remaining.length > 2) {
    parts.insert(0, remaining.substring(remaining.length - 2));
    remaining = remaining.substring(0, remaining.length - 2);
  }
  if (remaining.isNotEmpty) {
    parts.insert(0, remaining);
  }

  return '${isNegative ? '-' : ''}₹${parts.join(',')},$lastThree';
}

String formatRelativeTime(DateTime timestamp) {
  final diff = DateTime.now().difference(timestamp);
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 30) return '${diff.inDays}d ago';
  return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
}

/// Tabular-nums TextStyle helper for prices, counts, and roll numbers.
const TextStyle tabularMetricStyle = TextStyle(
  fontFeatures: [FontFeature.tabularFigures()],
);

class AdminStatusPill extends StatelessWidget {
  const AdminStatusPill({
    super.key,
    required this.label,
    required this.foreground,
    required this.background,
    this.icon,
    this.showDot = false,
  });

  final String label;
  final Color foreground;
  final Color background;
  final IconData? icon;
  final bool showDot;

  factory AdminStatusPill.success(String label, {IconData? icon}) {
    return AdminStatusPill(
      label: label,
      foreground: AdminPalette.emerald,
      background: AdminPalette.emeraldBg,
      icon: icon,
    );
  }

  factory AdminStatusPill.warning(String label, {IconData? icon}) {
    return AdminStatusPill(
      label: label,
      foreground: AdminPalette.amber,
      background: AdminPalette.amberBg,
      icon: icon,
    );
  }

  factory AdminStatusPill.danger(String label, {IconData? icon}) {
    return AdminStatusPill(
      label: label,
      foreground: AdminPalette.crimson,
      background: AdminPalette.crimsonBg,
      icon: icon,
    );
  }

  factory AdminStatusPill.info(String label, {IconData? icon}) {
    return AdminStatusPill(
      label: label,
      foreground: AdminPalette.accentDark,
      background: AdminPalette.accentSurface,
      icon: icon,
    );
  }

  factory AdminStatusPill.neutral(String label, {IconData? icon}) {
    return AdminStatusPill(
      label: label,
      foreground: AdminPalette.textSecondary,
      background: AdminPalette.surfaceSubtle,
      icon: icon,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: foreground.withValues(alpha: 0.18)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showDot) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ] else if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class KpiMetricCard extends StatelessWidget {
  const KpiMetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    this.accentColor = AdminPalette.accent,
    this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AdminPalette.textSecondary,
                  ),
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: accentColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tabularMetricStyle.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
              color: AdminPalette.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AdminPalette.textMuted),
          ),
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: AdminPalette.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: content,
      ),
    );
  }
}

class AdminSectionCard extends StatelessWidget {
  const AdminSectionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: AdminPalette.ink,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AdminPalette.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 12), trailing!],
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: AdminPalette.border),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

class AdminSearchField extends StatelessWidget {
  const AdminSearchField({
    super.key,
    required this.hintText,
    required this.value,
    required this.onChanged,
  });

  final String hintText;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      style: const TextStyle(fontSize: 14, color: AdminPalette.ink),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: const TextStyle(fontSize: 13, color: AdminPalette.textMuted),
        prefixIcon: const Icon(
          Icons.search_rounded,
          size: 19,
          color: AdminPalette.textMuted,
        ),
        filled: true,
        fillColor: AdminPalette.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AdminPalette.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AdminPalette.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AdminPalette.accent, width: 1.5),
        ),
      ),
    );
  }
}
