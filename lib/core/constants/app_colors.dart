import 'package:flutter/material.dart';

/// App color palette matching the Jastip Admin Design System specification.
class AppColors {
  AppColors._();

  // Primary
  static const Color primary = Color(0xFF5636C9);
  static const Color primaryDark = Color(0xFF39218E);
  static const Color secondary = Color(0xFFEEEAFE);

  // Background & Surfaces
  static const Color background = Color(0xFFF8F8FC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceContainerLow = Color(0xFFF2F3FF);
  static const Color surfaceContainer = Color(0xFFEAEDFF);
  static const Color surfaceContainerHigh = Color(0xFFE2E7FF);

  // Functional Status Colors
  static const Color success = Color(0xFF20B879);
  static const Color successLight = Color(0xFFE6F8F0);
  static const Color warning = Color(0xFFF4A340);
  static const Color warningLight = Color(0xFFFEF5E9);
  static const Color danger = Color(0xFFE94B59);
  static const Color dangerLight = Color(0xFFFDECEE);
  static const Color info = Color(0xFF2170E4);
  static const Color infoLight = Color(0xFFE8F1FC);

  // Typography & Neutral Colors
  static const Color textPrimary = Color(0xFF202033);
  static const Color textSecondary = Color(0xFF77778A);
  static const Color textMuted = Color(0xFF9E9EAF);
  static const Color border = Color(0xFFE7E5F0);
  static const Color divider = Color(0xFFF0EFF6);

  // Risk Level Colors
  static const Color riskNormal = Color(0xFF20B879);
  static const Color riskFragile = Color(0xFFF4A340);
  static const Color riskHighRisk = Color(0xFFE94B59);
  static const Color riskHardToFind = Color(0xFF8B5CF6);
}
