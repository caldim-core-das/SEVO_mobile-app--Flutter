import 'package:flutter/material.dart';

/// CalServices brand color tokens.
/// Extracted from the production web app at customer.caldimservices.online
abstract final class AppColors {
  // ── Primary brand ──
  static const Color primary = Color(0xFF1A7C5A);
  static const Color primaryDark = Color(0xFF0D4D38);
  static const Color primaryLight = Color(0xFF2E9D72);
  static const Color accent = Color(0xFF00A878);

  // ── Surfaces ──
  static const Color background = Color(0xFFF0F4F8);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFE8F5EF);
  static const Color cardSurface = Color(0xFFFFFFFF);

  // ── Text ──
  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ── Semantic ──
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDDEDFF);

  // ── Booking status colors ──
  static const Color statusNewRequest = Color(0xFF3B82F6);
  static const Color statusConfirmed = Color(0xFF1A7C5A);
  static const Color statusAssigned = Color(0xFF7C3AED);
  static const Color statusInProgress = Color(0xFFF59E0B);
  static const Color statusCompleted = Color(0xFF10B981);
  static const Color statusCancelled = Color(0xFFEF4444);
  static const Color statusRefundRequested = Color(0xFFD97706);

  // ── Chip / tag backgrounds ──
  static const Color chipPopularBg = Color(0xFFFEF3C7);
  static const Color chipPopularText = Color(0xFF92400E);
  static const Color chipEssentialBg = Color(0xFFE0F2FE);
  static const Color chipEssentialText = Color(0xFF075985);

  // ── Dividers / borders ──
  static const Color divider = Color(0xFFE5E7EB);
  static const Color border = Color(0xFFD1D5DB);

  // ── Shimmer ──
  static const Color shimmerBase = Color(0xFFE5E7EB);
  static const Color shimmerHighlight = Color(0xFFF3F4F6);
}
