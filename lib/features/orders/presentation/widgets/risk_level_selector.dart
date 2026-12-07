import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/risk_level_helper.dart';

class RiskLevelSelector extends StatelessWidget {
  final String selectedRiskLevel;
  final ValueChanged<String> onSelected;

  const RiskLevelSelector({
    super.key,
    required this.selectedRiskLevel,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tingkat Risiko (Risk Level)', style: AppTypography.labelMedium),
        const SizedBox(height: AppDimensions.spaceXs),
        Wrap(
          spacing: 8.0,
          runSpacing: 8.0,
          children: RiskLevelHelper.allLevels.map((level) {
            final isSelected = selectedRiskLevel == level;
            final color = RiskLevelHelper.getColor(level);
            final icon = RiskLevelHelper.getIcon(level);

            return ChoiceChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isSelected ? Colors.white : color,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    level,
                    style: AppTypography.labelSmall.copyWith(
                      color: isSelected ? Colors.white : AppColors.textPrimary,
                      fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
              selected: isSelected,
              selectedColor: color,
              backgroundColor: AppColors.surface,
              surfaceTintColor: Colors.transparent,
              side: BorderSide(
                color: isSelected ? color : AppColors.border,
                width: isSelected ? 1.5 : 1.0,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              onSelected: (selected) {
                if (selected) onSelected(level);
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}
