import 'package:flutter/material.dart';

/// Screen size breakpoints and layout helpers for mobile, tablet, and desktop.
abstract final class Responsive {
  static const double compactBreakpoint = 420;
  static const double mobileBreakpoint = 600;
  static const double desktopBreakpoint = 900;
  static const double tabletBreakpoint = 1024;
  static const double maxContentWidth = 1240;

  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < compactBreakpoint;

  static bool isMobile(BuildContext context) =>
      MediaQuery.sizeOf(context).width < mobileBreakpoint;

  static bool isTablet(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= mobileBreakpoint && width < tabletBreakpoint;
  }

  static bool isDesktop(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= desktopBreakpoint;

  /// Picks a value based on the current viewport width.
  static T value<T>(
    BuildContext context, {
    required T mobile,
    T? tablet,
    T? desktop,
  }) {
    if (isDesktop(context) && desktop != null) return desktop;
    if (isTablet(context) && tablet != null) return tablet;
    return mobile;
  }

  /// Returns responsive column count for marketplace listing grids.
  static int getGridColumnCount(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < mobileBreakpoint) return 2;
    if (width < 850) return 3;
    if (width < tabletBreakpoint) return 4;
    return 5;
  }

  /// Returns responsive column count for admin KPI cards and summary grids.
  static int getAdminGridColumnCount(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < mobileBreakpoint) return 1;
    if (width < desktopBreakpoint) return 2;
    if (width < 1200) return 3;
    return 4;
  }

  /// Returns responsive horizontal screen padding.
  static EdgeInsets getScreenPadding(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < mobileBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: 16);
    }
    if (width < tabletBreakpoint) {
      return const EdgeInsets.symmetric(horizontal: 24);
    }
    return const EdgeInsets.symmetric(horizontal: 32);
  }
}

/// Constrains child content width on wide displays and centers it cleanly.
class ResponsiveContainer extends StatelessWidget {
  const ResponsiveContainer({
    super.key,
    required this.child,
    this.maxWidth = Responsive.maxContentWidth,
    this.padding,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
      ),
    );
  }
}
