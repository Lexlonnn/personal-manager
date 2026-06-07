import 'package:flutter/material.dart';

/// Lexlonnn color palette.
///
/// All colors are defined as static constants to ensure consistency
/// across the entire application.
class AppColors {
  AppColors._();

  // ── Backgrounds ──────────────────────────────────────────────
  static const Color background = Color(0xFF0F1117);
  static const Color secondarySurface = Color(0xFF181C24);
  static const Color cardSurface = Color(0xFF222833);

  // ── Accent ───────────────────────────────────────────────────
  static const Color primaryAccent = Color(0xFF3B82F6);
  static const Color primaryAccentLight = Color(0xFF60A5FA);

  // ── Text ─────────────────────────────────────────────────────
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFB3BAC7);
  static const Color mutedText = Color(0xFF7D8696);

  // ── Priority ─────────────────────────────────────────────────
  static const Color high = Color(0xFFEF4444);
  static const Color medium = Color(0xFFF59E0B);
  static const Color low = Color(0xFF10B981);

  // ── Misc ─────────────────────────────────────────────────────
  static const Color divider = Color(0xFF2A3040);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color shimmer = Color(0xFF2A3040);
}
