import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../shared/models/ai_scan_result_model.dart';

/// Preview card showing AI scan results before auto-filling the form.
/// Admin can review and decide to apply or dismiss.
class AiResultPreview extends StatelessWidget {
  final AiScanResult result;
  final VoidCallback onApply;
  final VoidCallback onDismiss;

  const AiResultPreview({
    super.key,
    required this.result,
    required this.onApply,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final hasSuggestedName = result.suggestedItemName != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.infoLight,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.info, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Hasil Scan AI',
                  style:
                      AppTypography.titleMedium.copyWith(color: AppColors.info),
                ),
              ),
              if (result.classificationSuccess &&
                  !result.isPlaceholderClassification)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.info.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${(result.classificationConfidence * 100).toStringAsFixed(0)}%',
                    style: AppTypography.labelSmall
                        .copyWith(color: AppColors.info),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          // OCR Results
          if (result.ocrSuccess && hasSuggestedName) ...[
            _buildResultRow(
              icon: Icons.text_fields_rounded,
              label: 'Nama Barang',
              value: result.suggestedItemName!,
            ),
            const SizedBox(height: 6),
          ],

          // Classification Results
          if (result.classificationSuccess &&
              !result.isPlaceholderClassification) ...[
            _buildResultRow(
              icon: Icons.category_rounded,
              label: 'Kategori',
              value: _buildCategoryPath(),
            ),
            const SizedBox(height: 6),
          ],

          // Visual Attributes
          if (result.visualAttributes.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: result.visualAttributes.entries.map((e) {
                return Chip(
                  label: Text(
                    '${_humanizeKey(e.key)}: ${e.value}',
                    style: AppTypography.caption.copyWith(fontSize: 11),
                  ),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  labelPadding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
                  visualDensity: VisualDensity.compact,
                );
              }).toList(),
            ),
            const SizedBox(height: 6),
          ],

          // Placeholder warning
          if (result.isPlaceholderClassification) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.info_outline,
                      color: AppColors.warning, size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Model klasifikasi belum dilatih — kategori otomatis belum tersedia',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.warning,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // No OCR results message (manual fallback prompt)
          if (!hasSuggestedName) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warningLight,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  const Icon(Icons.text_fields,
                      color: AppColors.warning, size: 14),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Teks nama/merek tidak terdeteksi — silakan isi Nama Barang secara manual',
                      style: AppTypography.caption.copyWith(
                        color: AppColors.warning,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          // Action buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onDismiss,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                  ),
                  child: Text(
                    'Abaikan',
                    style: AppTypography.labelMedium
                        .copyWith(color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: (hasSuggestedName ||
                          (result.classificationSuccess &&
                              !result.isPlaceholderClassification))
                      ? onApply
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusSm,
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    'Gunakan Hasil',
                    style: AppTypography.labelMedium
                        .copyWith(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildResultRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        SizedBox(
          width: 80,
          child: Text(
            label,
            style: AppTypography.caption.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        Expanded(
          child: Text(value, style: AppTypography.bodySmall),
        ),
      ],
    );
  }

  String _buildCategoryPath() {
    final parts = <String>[];
    if (result.categoryLabel != null) parts.add(result.categoryLabel!);
    if (result.subcategoryLabel != null) parts.add(result.subcategoryLabel!);
    if (result.productTypeLabel != null) parts.add(result.productTypeLabel!);
    return parts.join(' > ');
  }

  String _humanizeKey(String key) {
    return key
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) =>
            w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
        .join(' ');
  }
}
