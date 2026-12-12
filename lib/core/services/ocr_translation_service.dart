import 'package:google_mlkit_language_id/google_mlkit_language_id.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';

typedef OcrLanguageDetector = Future<String> Function(String text);
typedef JapaneseTextTranslator = Future<String> Function(String text);

class OcrTranslationResult {
  final bool isJapanese;
  final String? translatedText;

  const OcrTranslationResult({
    required this.isJapanese,
    this.translatedText,
  });
}

class OcrTranslationService {
  OcrTranslationService({
    OcrLanguageDetector? detectLanguage,
    JapaneseTextTranslator? translateJapanese,
  })  : _detectLanguage = detectLanguage ?? _detectLanguageOnDevice,
        _translateJapanese = translateJapanese ?? _translateJapaneseOnDevice;

  static final OcrTranslationService instance = OcrTranslationService();

  final OcrLanguageDetector _detectLanguage;
  final JapaneseTextTranslator _translateJapanese;

  Future<OcrTranslationResult> translateIfJapanese(String text) async {
    final trimmedText = text.trim();
    if (trimmedText.isEmpty) {
      return const OcrTranslationResult(isJapanese: false);
    }

    final languageCode = await _detectLanguage(trimmedText);
    if (languageCode != 'ja') {
      return const OcrTranslationResult(isJapanese: false);
    }

    final translatedText = await _translateJapanese(trimmedText);
    if (translatedText.trim().isEmpty) {
      throw StateError('Terjemahan tidak menghasilkan teks.');
    }

    return OcrTranslationResult(
      isJapanese: true,
      translatedText: translatedText,
    );
  }

  static Future<String> _detectLanguageOnDevice(String text) async {
    final identifier = LanguageIdentifier(confidenceThreshold: 0.3);
    try {
      final languages = await identifier.identifyPossibleLanguages(text);
      return languages.any((language) => language.languageTag == 'ja')
          ? 'ja'
          : 'und';
    } finally {
      await identifier.close();
    }
  }

  static Future<String> _translateJapaneseOnDevice(String text) async {
    final translator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.japanese,
      targetLanguage: TranslateLanguage.indonesian,
    );
    try {
      return await translator.translateText(text);
    } finally {
      await translator.close();
    }
  }
}
