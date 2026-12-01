import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Wraps the Student App inside a realistic centered iPhone frame on Web
/// desktop/tablet viewports (inspired by `cityfix-app.web.app`), while keeping
/// native mobile builds and narrow mobile browsers full-screen.
class PhoneWebFrame extends StatelessWidget {
  const PhoneWebFrame({super.key, required this.child});

  final Widget child;

  static const double _phoneWidth = 390.0;
  static const double _phoneHeight = 844.0;
  static const Color _backdropBg = Color(0xFF0B1F3A);
  static const Color _backdropDeep = Color(0xFF071324);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Keep native mobile apps, widget tests, and mobile web browsers full-screen.
    if (!kIsWeb || media.size.width <= 520) {
      return child;
    }

    final showSidePanel = media.size.width >= 980;
    final availableHeight = (media.size.height - 40).clamp(480.0, 900.0);

    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-0.2, -0.3),
          radius: 1.35,
          colors: [Color(0xFF132D52), _backdropBg, _backdropDeep],
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (showSidePanel) ...[
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: const _DesktopBackdropPanel(),
                  ),
                  const SizedBox(width: 56),
                ],
                SizedBox(
                  height: availableHeight,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: _IPhoneBezel(
                      phoneWidth: _phoneWidth,
                      phoneHeight: _phoneHeight,
                      parentMedia: media,
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DesktopBackdropPanel extends StatelessWidget {
  const _DesktopBackdropPanel();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0xFF2563EB).withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: const Color(0xFF60A5FA).withValues(alpha: 0.35),
            ),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.verified_rounded, size: 14, color: Color(0xFF34D399)),
              SizedBox(width: 6),
              Text(
                'BUEST VERIFIED CAMPUS EXCHANGE',
                style: TextStyle(
                  color: Color(0xFFE2E8F0),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                'assets/images/campuskart_logo_mark.png',
                width: 44,
                height: 44,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'CampusKart',
              style: TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text(
          'Buy, sell, and coordinate safe on-campus meetups with BUEST peers without exposing phone numbers.',
          style: TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 14.5,
            height: 1.55,
          ),
        ),
        const SizedBox(height: 24),
        const _FeatureBullet(
          icon: Icons.bolt_rounded,
          title: 'Real-Time Firestore Sync',
          subtitle: 'Live campus catalog, watchlist, and 1-to-1 buyer chat',
        ),
        const SizedBox(height: 12),
        const _FeatureBullet(
          icon: Icons.auto_awesome_outlined,
          title: 'AI Listing & Price Assist',
          subtitle: 'FastAPI + Groq copywriter, INR price check, and smart replies',
        ),
        const SizedBox(height: 12),
        const _FeatureBullet(
          icon: Icons.location_on_outlined,
          title: 'On-Campus Handoff',
          subtitle: 'Cash or UPI in person at verified BUEST meetup spots',
        ),
      ],
    );
  }
}

class _FeatureBullet extends StatelessWidget {
  const _FeatureBullet({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: Icon(icon, size: 16, color: const Color(0xFF60A5FA)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IPhoneBezel extends StatelessWidget {
  const _IPhoneBezel({
    required this.phoneWidth,
    required this.phoneHeight,
    required this.parentMedia,
    required this.child,
  });

  final double phoneWidth;
  final double phoneHeight;
  final MediaQueryData parentMedia;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const double bezelThickness = 12.0;
    const double outerRadius = 54.0;
    const double screenRadius = 44.0;
    const double topSafeInset = 48.0;
    const double bottomSafeInset = 20.0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Left hardware silent + volume buttons
        Positioned(
          left: -3,
          top: 120,
          child: Container(
            width: 3,
            height: 28,
            decoration: const BoxDecoration(
              color: Color(0xFF334155),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(2)),
            ),
          ),
        ),
        Positioned(
          left: -3,
          top: 170,
          child: Container(
            width: 3,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFF334155),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(2)),
            ),
          ),
        ),
        Positioned(
          left: -3,
          top: 234,
          child: Container(
            width: 3,
            height: 52,
            decoration: const BoxDecoration(
              color: Color(0xFF334155),
              borderRadius: BorderRadius.horizontal(left: Radius.circular(2)),
            ),
          ),
        ),
        // Right power button
        Positioned(
          right: -3,
          top: 196,
          child: Container(
            width: 3,
            height: 74,
            decoration: const BoxDecoration(
              color: Color(0xFF334155),
              borderRadius: BorderRadius.horizontal(right: Radius.circular(2)),
            ),
          ),
        ),
        // Outer titanium bezel
        Container(
          width: phoneWidth + bezelThickness * 2,
          height: phoneHeight + bezelThickness * 2,
          padding: const EdgeInsets.all(bezelThickness),
          decoration: BoxDecoration(
            color: const Color(0xFF0A0F1A),
            borderRadius: BorderRadius.circular(outerRadius),
            border: Border.all(color: const Color(0xFF334155), width: 2.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 48,
                offset: const Offset(0, 24),
              ),
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.14),
                blurRadius: 64,
                spreadRadius: 2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(screenRadius),
            child: SizedBox(
              width: phoneWidth,
              height: phoneHeight,
              child: Stack(
                children: [
                  MediaQuery(
                    data: parentMedia.copyWith(
                      size: Size(phoneWidth, phoneHeight),
                      padding: const EdgeInsets.only(
                        top: topSafeInset,
                        bottom: bottomSafeInset,
                      ),
                      viewPadding: const EdgeInsets.only(
                        top: topSafeInset,
                        bottom: bottomSafeInset,
                      ),
                      devicePixelRatio: 2.0,
                    ),
                    child: child,
                  ),

                  // Simulated iPhone status bar + Dynamic Island
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topSafeInset,
                    child: IgnorePointer(child: _IPhoneStatusBar()),
                  ),

                  // Bottom iPhone home indicator bar
                  Positioned(
                    bottom: 7,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 124,
                          height: 4.5,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _IPhoneStatusBar extends StatelessWidget {
  const _IPhoneStatusBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                '9:41',
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.signal_cellular_alt_rounded,
                    size: 14,
                    color: Color(0xFF0F172A),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.wifi_rounded, size: 14, color: Color(0xFF0F172A)),
                  SizedBox(width: 4),
                  Icon(
                    Icons.battery_full_rounded,
                    size: 16,
                    color: Color(0xFF0F172A),
                  ),
                ],
              ),
            ],
          ),
          // Dynamic Island
          Positioned(
            top: 10,
            child: Container(
              width: 106,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF090D16),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E293B),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0xFF0F172A),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
