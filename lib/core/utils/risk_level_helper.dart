import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Helper for order risk levels (Normal, Fragile, High Risk, Hard to Find).
class RiskLevelHelper {
  RiskLevelHelper._();

  static const List<String> allLevels = [
    'Normal',
    'Fragile',
    'High Risk',
    'Hard to Find',
  ];

  static Color getColor(String? riskLevel) {
    switch (riskLevel) {
      case 'Fragile':
        return AppColors.riskFragile;
      case 'High Risk':
        return AppColors.riskHighRisk;
      case 'Hard to Find':
        return AppColors.riskHardToFind;
      case 'Normal':
      default:
        return AppColors.riskNormal;
    }
  }

  static Color getBackgroundColor(String? riskLevel) {
    switch (riskLevel) {
      case 'Fragile':
        return AppColors.warningLight;
      case 'High Risk':
        return AppColors.dangerLight;
      case 'Hard to Find':
        return const Color(0xFFF3EEFF);
      case 'Normal':
      default:
        return AppColors.successLight;
    }
  }

  static IconData getIcon(String? riskLevel) {
    switch (riskLevel) {
      case 'Fragile':
        return Icons.wine_bar_outlined;
      case 'High Risk':
        return Icons.warning_amber_rounded;
      case 'Hard to Find':
        return Icons.search_outlined;
      case 'Normal':
      default:
        return Icons.check_circle_outline;
    }
  }
}
