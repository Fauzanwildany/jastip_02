import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';

/// Button for extracting the item name from a selected product image.
class OcrScanButton extends StatelessWidget {
  final bool isScanning;
  final VoidCallback onPressed;

  const OcrScanButton({
    super.key,
    required this.isScanning,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: isScanning ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          shape: RoundedRectangleBorder(
            borderRadius: AppDimensions.borderRadiusMd,
          ),
          backgroundColor: AppColors.surface,
        ),
        icon: isScanning
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: AppColors.primary,
                ),
              )
            : const Icon(Icons.text_fields_rounded, size: 20),
        label: Text(
          isScanning ? 'Membaca teks...' : 'OCR — Isi Nama Barang',
          style: AppTypography.labelMedium.copyWith(
            color: isScanning ? AppColors.textMuted : AppColors.primary,
          ),
        ),
      ),
    );
  }
}
