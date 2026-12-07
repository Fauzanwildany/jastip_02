import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/shared/models/ai_scan_result_model.dart';

void main() {
  group('AiScanResult Tests', () {
    test('suggestedItemName combines brandText and productNameText', () {
      const result = AiScanResult(
        brandText: 'SHISEIDO',
        productNameText: 'Anessa Sunscreen Gold',
        rawOcrText: 'SHISEIDO\nAnessa Sunscreen Gold',
        ocrSuccess: true,
      );

      expect(result.suggestedItemName, 'SHISEIDO — Anessa Sunscreen Gold');
    });

    test('suggestedItemName returns only available field when one is null', () {
      const brandOnly = AiScanResult(
        brandText: 'UNIQLO',
        rawOcrText: 'UNIQLO',
        ocrSuccess: true,
      );
      expect(brandOnly.suggestedItemName, 'UNIQLO');

      const productOnly = AiScanResult(
        productNameText: 'Kaos Lengan Panjang',
        rawOcrText: 'Kaos Lengan Panjang',
        ocrSuccess: true,
      );
      expect(productOnly.suggestedItemName, 'Kaos Lengan Panjang');
    });

    test('suggestedItemName returns null when both are empty or null', () {
      const empty = AiScanResult(
        rawOcrText: '',
        ocrSuccess: true,
      );
      expect(empty.suggestedItemName, isNull);
    });

    test('suggestedNotes formats category hierarchy and visual attributes', () {
      const result = AiScanResult(
        rawOcrText: '',
        categoryId: 'fashion_accessories',
        categoryLabel: 'Fashion dan Aksesori',
        subcategoryId: 'clothing_tops',
        subcategoryLabel: 'Atasan',
        productTypeId: 'short_sleeve_tshirt',
        productTypeLabel: 'Kaos lengan pendek',
        visualAttributes: {'dominant_color': 'hitam', 'pattern': 'graphic_print'},
        classificationSuccess: true,
      );

      expect(
        result.suggestedNotes,
        '[Kategori] Fashion dan Aksesori > Atasan > Kaos lengan pendek\n[Warna] hitam | [Pola] graphic_print',
      );
    });
  });
}
