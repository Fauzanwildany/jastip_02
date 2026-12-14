import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/core/services/ocr_translation_service.dart';

void main() {
  group('OcrTranslationService', () {
    test('translates Japanese text into Indonesian', () async {
      String? translatedInput;
      final service = OcrTranslationService(
        detectLanguage: (_) async => 'ja',
        translateJapanese: (text) async {
          translatedInput = text;
          return 'Teh hijau';
        },
      );

      final result = await service.translateIfJapanese('  緑茶  ');

      expect(translatedInput, '緑茶');
      expect(result.isJapanese, isTrue);
      expect(result.translatedText, 'Teh hijau');
    });

    test('does not translate text that is not Japanese', () async {
      var translationCalled = false;
      final service = OcrTranslationService(
        detectLanguage: (_) async => 'en',
        translateJapanese: (_) async {
          translationCalled = true;
          return 'should not be used';
        },
      );

      final result = await service.translateIfJapanese('Green tea');

      expect(result.isJapanese, isFalse);
      expect(result.translatedText, isNull);
      expect(translationCalled, isFalse);
    });

    test('returns untranslated state for empty input without detection',
        () async {
      var detectionCalled = false;
      final service = OcrTranslationService(
        detectLanguage: (_) async {
          detectionCalled = true;
          return 'ja';
        },
        translateJapanese: (_) async => 'hasil',
      );

      final result = await service.translateIfJapanese('  ');

      expect(result.isJapanese, isFalse);
      expect(result.translatedText, isNull);
      expect(detectionCalled, isFalse);
    });
  });
}
