import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';

/// Clean status badge for orders and trips.
class StatusBadge extends StatelessWidget {
  final String status;
  final bool isTrip;

  const StatusBadge({
    super.key,
    required this.status,
    this.isTrip = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    String label = status;

    if (isTrip) {
      switch (status.toLowerCase()) {
        case 'active':
          bgColor = AppColors.successLight;
          textColor = AppColors.success;
          label = 'Aktif';
          break;
        case 'packing':
          bgColor = AppColors.warningLight;
          textColor = AppColors.warning;
          label = 'Packing';
          break;
        case 'completed':
          bgColor = AppColors.surfaceContainer;
          textColor = AppColors.textSecondary;
          label = 'Selesai';
          break;
        default:
          bgColor = AppColors.surfaceContainer;
          textColor = AppColors.textSecondary;
      }
    } else {
      switch (status) {
        case 'Bought':
          bgColor = AppColors.successLight;
          textColor = AppColors.success;
          label = 'Dibeli';
          break;
        case 'Out of Stock':
          bgColor = AppColors.dangerLight;
          textColor = AppColors.danger;
          label = 'Habis';
          break;
        case 'Packed':
          bgColor = const Color(0xFFF3EEFF);
          textColor = AppColors.primary;
          label = 'Dipacking';
          break;
        case 'Pending':
        default:
          bgColor = AppColors.warningLight;
          textColor = AppColors.warning;
          label = 'Pending';
          break;
      }
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
