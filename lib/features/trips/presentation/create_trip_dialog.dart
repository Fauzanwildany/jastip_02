import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/models/trip_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import 'trip_controller.dart';

class CreateTripDialog extends ConsumerStatefulWidget {
  final TripModel? tripToEdit;

  const CreateTripDialog({super.key, this.tripToEdit});

  static Future<TripModel?> show(BuildContext context, {TripModel? tripToEdit}) {
    return showDialog<TripModel>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CreateTripDialog(tripToEdit: tripToEdit),
    );
  }

  @override
  ConsumerState<CreateTripDialog> createState() => _CreateTripDialogState();
}

class _CreateTripDialogState extends ConsumerState<CreateTripDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _destinationController;
  late DateTime _startDate;
  late DateTime _endDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.tripToEdit?.tripName ?? '');
    _destinationController = TextEditingController(text: widget.tripToEdit?.destination ?? '');
    _startDate = widget.tripToEdit?.startDate ?? DateTime.now();
    _endDate = widget.tripToEdit?.endDate ?? DateTime.now().add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _destinationController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2024),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );

    if (range != null) {
      setState(() {
        _startDate = range.start;
        _endDate = range.end;
      });
    }
  }

  Future<void> _saveTrip() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(tripRepositoryProvider);
      TripModel saved;

      if (widget.tripToEdit != null) {
        saved = widget.tripToEdit!.copyWith(
          tripName: _nameController.text.trim(),
          destination: _destinationController.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
        );
        await repo.updateTrip(saved);
      } else {
        final newTrip = TripModel(
          id: const Uuid().v4(),
          tripName: _nameController.text.trim(),
          destination: _destinationController.text.trim(),
          startDate: _startDate,
          endDate: _endDate,
          status: 'active',
          createdAt: DateTime.now(),
        );
        saved = await repo.createTrip(newTrip);
      }

      // Refresh providers
      ref.invalidate(allTripsProvider);
      ref.invalidate(activeTripsProvider);
      ref.read(selectedTripProvider.notifier).selectTrip(saved);

      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.tripToEdit != null;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLg),
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Informasi Trip' : 'Buat Trip Baru',
                      style: AppTypography.headlineSmall,
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppColors.textSecondary),
                      onPressed: () => Navigator.of(context).pop(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                AppTextField(
                  label: 'Nama Trip',
                  hint: 'contoh: Trip Jepang November 2026',
                  controller: _nameController,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Nama trip wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Negara / Kota Tujuan',
                  hint: 'contoh: Tokyo & Osaka, Jepang',
                  controller: _destinationController,
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Tujuan wajib diisi' : null,
                ),
                const SizedBox(height: 14),
                Text(
                  'Periode Tanggal Perjalanan',
                  style: AppTypography.labelMedium,
                ),
                const SizedBox(height: AppDimensions.space2xs),
                InkWell(
                  onTap: _pickDateRange,
                  borderRadius: AppDimensions.borderRadiusMd,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.border),
                      borderRadius: AppDimensions.borderRadiusMd,
                      color: AppColors.surface,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_outlined, size: 20, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            DateFormatter.formatRange(_startDate, _endDate),
                            style: AppTypography.bodyMedium,
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Batal',
                        variant: AppButtonVariant.secondary,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AppButton(
                        label: isEditing ? 'Simpan' : 'Buat Trip',
                        isLoading: _isLoading,
                        onPressed: _saveTrip,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
