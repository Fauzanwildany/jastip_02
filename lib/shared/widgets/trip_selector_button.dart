import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/utils/date_formatter.dart';
import '../models/trip_model.dart';

class TripSelectorButton extends StatelessWidget {
  final List<TripModel> trips;
  final TripModel selectedTrip;
  final ValueChanged<TripModel> onSelected;

  const TripSelectorButton({
    super.key,
    required this.trips,
    required this.selectedTrip,
    required this.onSelected,
  });

  Future<void> _showTripPicker(BuildContext context) async {
    final trip = await showModalBottomSheet<TripModel>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 16),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text('Pilih Trip', style: AppTypography.titleLarge),
            ),
            for (final item in trips)
              ListTile(
                leading: Icon(
                  item.id == selectedTrip.id
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: item.id == selectedTrip.id
                      ? AppColors.primary
                      : AppColors.textMuted,
                ),
                title: Text(item.tripName),
                subtitle: Text(
                  '${item.destination} • ${DateFormatter.formatRange(item.startDate, item.endDate)}',
                ),
                onTap: () => Navigator.of(context).pop(item),
              ),
          ],
        ),
      ),
    );

    if (trip != null) {
      onSelected(trip);
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: trips.isEmpty ? null : () => _showTripPicker(context),
      icon: const Icon(Icons.swap_horiz_rounded, size: 18),
      label: const Text('Ganti Trip'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        visualDensity: VisualDensity.compact,
        textStyle: AppTypography.labelMedium,
      ),
    );
  }
}
