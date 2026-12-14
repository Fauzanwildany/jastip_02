import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/features/orders/presentation/widgets/ocr_result_card.dart';

void main() {
  testWidgets('shows source and translation with manual-use and copy actions',
      (tester) async {
    var originalCopied = false;
    var translationCopied = false;
    var translationUsed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OcrResultCard(
            originalText: '緑茶',
            isCheckingLanguage: false,
            isJapanese: true,
            translatedText: 'Teh hijau',
            translationError: null,
            onCopyOriginal: () => originalCopied = true,
            onCopyTranslation: () => translationCopied = true,
            onUseTranslation: () => translationUsed = true,
          ),
        ),
      ),
    );

    expect(find.text('Teks Asli'), findsOneWidget);
    expect(find.text('緑茶'), findsOneWidget);
    expect(find.text('Terjemahan Bahasa Indonesia'), findsOneWidget);
    expect(find.text('Teh hijau'), findsOneWidget);

    await tester.tap(find.byTooltip('Salin teks asli'));
    await tester.tap(find.byTooltip('Salin terjemahan'));
    await tester.tap(find.text('Gunakan terjemahan'));

    expect(originalCopied, isTrue);
    expect(translationCopied, isTrue);
    expect(translationUsed, isTrue);
  });

  testWidgets('keeps the original OCR text visible when translation fails',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OcrResultCard(
            originalText: '緑茶',
            isCheckingLanguage: false,
            isJapanese: false,
            translatedText: null,
            translationError: 'Model terjemahan tidak tersedia',
            onCopyOriginal: () {},
            onCopyTranslation: null,
            onUseTranslation: null,
          ),
        ),
      ),
    );

    expect(find.text('緑茶'), findsOneWidget);
    expect(
        find.textContaining('Model terjemahan tidak tersedia'), findsOneWidget);
    expect(find.text('Terjemahan Bahasa Indonesia'), findsNothing);
  });
}
