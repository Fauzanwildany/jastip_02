import 'package:flutter/material.dart';
import '../../core/constants/app_typography.dart';
import '../../core/utils/risk_level_helper.dart';

/// Reusable badge indicating the risk level of an item.
class RiskBadge extends StatelessWidget {
  final String riskLevel;
  final bool showIcon;

  const RiskBadge({
    super.key,
    required this.riskLevel,
    this.showIcon = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = RiskLevelHelper.getColor(riskLevel);
    final bgColor = RiskLevelHelper.getBackgroundColor(riskLevel);
    final icon = RiskLevelHelper.getIcon(riskLevel);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showIcon) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            riskLevel,
            style: AppTypography.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
