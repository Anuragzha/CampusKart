import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:campus_kart/src/features/admin/presentation/providers/admin_providers.dart';
import 'package:campus_kart/src/features/admin/presentation/widgets/admin_ui_components.dart';

/// BUEST CampusKart Moderator sign-in screen (/admin/login).
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isSigningIn = false;
  String? _errorText;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn() async {
    if (_isSigningIn) return;
    setState(() {
      _isSigningIn = true;
      _errorText = null;
    });

    final err = await ref
        .read(adminAuthProvider.notifier)
        .signInWithCredentials(
          email: _emailController.text,
          password: _passwordController.text,
        );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _isSigningIn = false;
        _errorText = err;
      });
      return;
    }
    setState(() => _isSigningIn = false);
    context.go('/admin/overview');
  }

  void _handleDemoSignIn() {
    ref.read(adminAuthProvider.notifier).signInDemoModerator();
    context.go('/admin/overview');
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isSplit = width >= 880;

    return Scaffold(
      backgroundColor: AdminPalette.canvas,
      body: isSplit
          ? Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Container(
                    color: AdminPalette.sidebarBg,
                    padding: const EdgeInsets.all(48),
                    child: const _ConsoleIdentityPanel(),
                  ),
                ),
                Expanded(
                  flex: 6,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(32),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _buildLoginCard(),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _CompactBrandHeader(),
                      const SizedBox(height: 20),
                      _buildLoginCard(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildLoginCard() {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: AdminPalette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminPalette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              AdminStatusPill.info(
                'Moderator Access',
                icon: Icons.verified_user_outlined,
              ),
              const Spacer(),
              const Text(
                'BUEST Campus',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AdminPalette.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'Sign in to Admin Console',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              color: AdminPalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Review flagged listings, verify BUEST student IDs, and manage safe campus meetup spots.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AdminPalette.textSecondary,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Moderator Email',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AdminPalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: AdminPalette.ink, fontSize: 14),
            decoration: _inputDecoration(
              hint: 'admin@campuskart.com',
              icon: Icons.alternate_email_rounded,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Password',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AdminPalette.ink,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            style: const TextStyle(color: AdminPalette.ink, fontSize: 14),
            onSubmitted: (_) => _handleSignIn(),
            decoration:
                _inputDecoration(
                  hint: 'Enter moderator passphrase',
                  icon: Icons.lock_outline_rounded,
                ).copyWith(
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                      color: AdminPalette.textMuted,
                    ),
                  ),
                ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AdminPalette.crimsonBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AdminPalette.crimson.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 17,
                    color: AdminPalette.crimson,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AdminPalette.crimson,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _isSigningIn ? null : _handleSignIn,
            style: FilledButton.styleFrom(
              backgroundColor: AdminPalette.ink,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: _isSigningIn
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Sign In as Moderator',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                  ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(child: Divider(color: AdminPalette.border)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'DEMO WORKSPACE',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.6,
                    color: AdminPalette.textMuted,
                  ),
                ),
              ),
              const Expanded(child: Divider(color: AdminPalette.border)),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _isSigningIn ? null : _handleDemoSignIn,
            style: OutlinedButton.styleFrom(
              foregroundColor: AdminPalette.accentDark,
              backgroundColor: AdminPalette.accentSurface,
              side: BorderSide(
                color: AdminPalette.accent.withValues(alpha: 0.35),
              ),
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: const Text(
              'Quick Demo Admin Entry',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Demo session uses Dr. Vikram Rana (Senior Moderator) with live FastAPI fallback.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AdminPalette.textMuted),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13.5, color: AdminPalette.textMuted),
      prefixIcon: Icon(icon, size: 18, color: AdminPalette.textMuted),
      filled: true,
      fillColor: AdminPalette.canvas,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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
    );
  }
}

class _ConsoleIdentityPanel extends StatelessWidget {
  const _ConsoleIdentityPanel();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AdminPalette.accent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.shield_outlined,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CampusKart Admin',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Baddi University (BUEST)',
                  style: TextStyle(
                    color: AdminPalette.sidebarMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Campus Marketplace Trust & Safety Operations',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
                height: 1.2,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Centralized moderation console for BUEST student listings, AI risk screening, dispute resolution, and verified on-campus meetup zones.',
              style: TextStyle(
                color: AdminPalette.sidebarText,
                fontSize: 14.5,
                height: 1.55,
              ),
            ),
            const SizedBox(height: 28),
            _FeatureLine(
              icon: Icons.psychology_outlined,
              title: 'Automated Risk Screening',
              detail:
                  'Detects embedded phone numbers, off-platform redirects, and prohibited hostel items.',
            ),
            const SizedBox(height: 14),
            _FeatureLine(
              icon: Icons.badge_outlined,
              title: 'Student Roll Verification',
              detail:
                  'Verify BUEST roll numbers (e.g. 23UCS102) and hostel residency before active trading.',
            ),
            const SizedBox(height: 14),
            _FeatureLine(
              icon: Icons.location_on_outlined,
              title: 'Safe Meetup Governance',
              detail:
                  'Manage CCTV-covered campus exchange points from Central Library to Hostel Gates.',
            ),
          ],
        ),
        const Text(
          'Dedicated Moderator Entry • Zero Student Data Exposed Publicly',
          style: TextStyle(color: AdminPalette.sidebarMuted, fontSize: 12),
        ),
      ],
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AdminPalette.sidebarSurface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AdminPalette.sidebarBorder),
          ),
          child: Icon(icon, size: 17, color: AdminPalette.sidebarText),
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
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                detail,
                style: const TextStyle(
                  color: AdminPalette.sidebarMuted,
                  fontSize: 12.5,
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

class _CompactBrandHeader extends StatelessWidget {
  const _CompactBrandHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AdminPalette.sidebarBg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.shield_outlined,
            color: Colors.white,
            size: 19,
          ),
        ),
        const SizedBox(width: 10),
        const Text(
          'CampusKart Admin • BUEST',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AdminPalette.ink,
          ),
        ),
      ],
    );
  }
}
