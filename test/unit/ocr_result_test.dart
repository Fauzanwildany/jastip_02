import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/core/services/ocr_service.dart';

void main() {
  group('OcrResult', () {
    test('suggestedItemName combines brand and product name', () {
      const result = OcrResult(
        brandText: 'SHISEIDO',
        productNameText: 'Anessa Sunscreen Gold',
      );

      expect(result.suggestedItemName, 'SHISEIDO — Anessa Sunscreen Gold');
    });

    test('suggestedItemName returns the available trimmed value', () {
      const brandOnly = OcrResult(brandText: ' UNIQLO ');
      const productOnly = OcrResult(productNameText: ' Kaos Lengan Panjang ');

      expect(brandOnly.suggestedItemName, 'UNIQLO');
      expect(productOnly.suggestedItemName, 'Kaos Lengan Panjang');
    });

    test('suggestedItemName is null when no name is found', () {
      const result = OcrResult(brandText: ' ', productNameText: null);

      expect(result.suggestedItemName, isNull);
    });
  });
}
