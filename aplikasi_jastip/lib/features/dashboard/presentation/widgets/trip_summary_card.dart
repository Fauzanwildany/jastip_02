import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../shared/models/trip_model.dart';
import '../../../../shared/widgets/status_badge.dart';

class TripSummaryCard extends StatelessWidget {
  final TripModel trip;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final ValueChanged<String> onStatusChange;

  const TripSummaryCard({
    super.key,
    required this.trip,
    this.isSelected = false,
    required this.onSelect,
    required this.onEdit,
    required this.onStatusChange,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(
          color: isSelected ? AppColors.primary : AppColors.border,
          width: isSelected ? 2.0 : 1.0,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ]
            : null,
      ),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.secondary,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.flight_takeoff_rounded, size: 14, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(
                      trip.destination,
                      style: AppTypography.labelSmall.copyWith(color: AppColors.primary),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              StatusBadge(status: trip.status, isTrip: true),
              const SizedBox(width: 4),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 20, color: AppColors.textSecondary),
                onSelected: (val) {
                  if (val == 'edit') {
                    onEdit();
                  } else {
                    onStatusChange(val);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit Trip')),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: 'active', child: Text('Ubah Status: Aktif')),
                  const PopupMenuItem(value: 'packing', child: Text('Ubah Status: Packing')),
                  const PopupMenuItem(value: 'completed', child: Text('Ubah Status: Selesai')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(trip.tripName, style: AppTypography.titleLarge),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.date_range_outlined, size: 14, color: AppColors.textSecondary),
              const SizedBox(width: 4),
              Text(
                DateFormatter.formatRange(trip.startDate, trip.endDate),
                style: AppTypography.bodySmall,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              if (isSelected) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.successLight,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check, size: 14, color: AppColors.success),
                      const SizedBox(width: 4),
                      Text(
                        'Trip Sesi Saat Ini',
                        style: AppTypography.labelSmall.copyWith(color: AppColors.success),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                OutlinedButton.icon(
                  onPressed: onSelect,
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Jadikan Trip Aktif'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    minimumSize: const Size(0, AppDimensions.buttonHeight),
                    side: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
