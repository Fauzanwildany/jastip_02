import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';

class OcrResultCard extends StatelessWidget {
  final String originalText;
  final bool isCheckingLanguage;
  final bool isJapanese;
  final String? translatedText;
  final String? translationError;
  final VoidCallback onCopyOriginal;
  final VoidCallback? onCopyTranslation;
  final VoidCallback? onUseTranslation;

  const OcrResultCard({
    super.key,
    required this.originalText,
    required this.isCheckingLanguage,
    required this.isJapanese,
    required this.translatedText,
    required this.translationError,
    required this.onCopyOriginal,
    required this.onCopyTranslation,
    required this.onUseTranslation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppDimensions.borderRadiusMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Hasil OCR', style: AppTypography.titleMedium),
          const SizedBox(height: 10),
          _OcrTextSection(
            title: 'Teks Asli',
            text: originalText,
            copyTooltip: 'Salin teks asli',
            onCopy: onCopyOriginal,
          ),
          if (isCheckingLanguage) ...[
            const SizedBox(height: 12),
            const Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 8),
                Expanded(child: Text('Mendeteksi bahasa dan menerjemahkan...')),
              ],
            ),
          ] else if (translationError != null) ...[
            const Divider(height: 24),
            Text(
              'Terjemahan tidak tersedia. Teks asli tetap tersedia dan tidak diubah.'
              '\n$translationError',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.warning,
              ),
            ),
          ] else if (isJapanese) ...[
            const Divider(height: 24),
            if (translatedText != null) ...[
              _OcrTextSection(
                title: 'Terjemahan Bahasa Indonesia',
                text: translatedText!,
                copyTooltip: 'Salin terjemahan',
                onCopy: onCopyTranslation,
              ),
              if (onUseTranslation != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: onUseTranslation,
                    icon: const Icon(Icons.drive_file_rename_outline),
                    label: const Text('Gunakan terjemahan'),
                  ),
                ),
              ],
            ] else
              Text(
                'Terjemahan gagal. Teks asli tetap tersedia dan tidak diubah.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.warning,
                ),
              ),
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Teks bukan bahasa Jepang; hasil OCR ditampilkan tanpa terjemahan.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OcrTextSection extends StatelessWidget {
  final String title;
  final String text;
  final String copyTooltip;
  final VoidCallback? onCopy;

  const _OcrTextSection({
    required this.title,
    required this.text,
    required this.copyTooltip,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: AppTypography.labelMedium)),
            IconButton(
              tooltip: copyTooltip,
              onPressed: onCopy,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.copy_rounded, size: 18),
            ),
          ],
        ),
        SelectableText(text, style: AppTypography.bodySmall),
      ],
    );
  }
}
