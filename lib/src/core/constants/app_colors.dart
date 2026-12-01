import 'package:flutter/material.dart';

/// Core color tokens for the CampusKart design system.
///
/// Intentional Swiss/editorial marketplace palette:
/// deep ink (#0F172A), clean off-white (#F8FAFC), pure white (#FFFFFF)
/// surfaces with crisp 1px #E2E8F0 hairline borders, restrained Cobalt
/// (#1D4ED8 / #2563EB) accent, Emerald (#059669) for verified/new, and
/// Amber (#D97706) for reserved/featured states.
abstract final class AppColors {
  // ── Primary Cobalt Accent ───────────────────────────────────────────────
  static const Color primary = Color(0xFF2563EB);
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primarySurface = Color(0xFFEFF6FF);
  static const Color primaryBorder = Color(0xFFBFDBFE);

  // ── Deep Ink / Navy ─────────────────────────────────────────────────────
  static const Color ink = Color(0xFF0F172A);
  static const Color navy = Color(0xFF0F172A);
  static const Color navyElevated = Color(0xFF1E293B);
  static const Color navyLight = Color(0xFF334155);

  // ── Surfaces & Hairline Borders ─────────────────────────────────────────
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);
  static const Color cardBorder = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);
  static const Color cardShadow = Color(0x080F172A);

  // ── Typography Hierarchy ────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textHint = Color(0xFF94A3B8);

  // ── Semantic Status: Emerald (Verified / New / Active) ──────────────────
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldSurface = Color(0xFFECFDF5);
  static const Color emeraldBorder = Color(0xFFA7F3D0);
  static const Color success = emerald;
  static const Color successSurface = emeraldSurface;

  // ── Semantic Status: Amber (Reserved / Featured) ────────────────────────
  static const Color amber = Color(0xFFD97706);
  static const Color amberSurface = Color(0xFFFFFBEB);
  static const Color amberBorder = Color(0xFFFDE68A);
  static const Color featured = amber;

  // ── Semantic Status: Danger / Error ─────────────────────────────────────
  static const Color error = Color(0xFFDC2626);
  static const Color errorSurface = Color(0xFFFEF2F2);
  static const Color errorBorder = Color(0xFFFECACA);

  // ── Condition & Marketplace Badges ──────────────────────────────────────
  static const Color newBadgeBg = emeraldSurface;
  static const Color newBadgeText = emerald;
  static const Color likeNewBadgeBg = primarySurface;
  static const Color likeNewBadgeText = primaryDark;
  static const Color usedBadgeBg = surfaceMuted;
  static const Color usedBadgeText = Color(0xFF334155);
  static const Color fairBadgeBg = amberSurface;
  static const Color fairBadgeText = amber;

  // ── Listing Status Badges ───────────────────────────────────────────────
  static const Color activeBadgeBg = emeraldSurface;
  static const Color activeBadgeText = emerald;
  static const Color reservedBadgeBg = amberSurface;
  static const Color reservedBadgeText = amber;
  static const Color soldBadgeBg = surfaceMuted;
  static const Color soldBadgeText = Color(0xFF475569);

  // ── Inbox Direction Badges ──────────────────────────────────────────────
  static const Color buyingBadgeBg = emeraldSurface;
  static const Color buyingBadgeText = emerald;
  static const Color sellingBadgeBg = amberSurface;
  static const Color sellingBadgeText = amber;

  // ── Functional Accents ──────────────────────────────────────────────────
  static const Color negotiableBadge = emerald;
  static const Color verifiedBadge = emerald;

  // ── Compatibility Aliases ───────────────────────────────────────────────
  static const Color teal = emerald;
  static const Color tealLight = emeraldSurface;
  static const Color slate = Color(0xFF334155);
  static const Color blue = primary;
}
