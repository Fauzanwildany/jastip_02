import 'dart:io';
import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Data class for OCR extraction results.
class OcrResult {
  final String? brandText;
  final String? productNameText;
  final String rawText;
  final bool success;
  final String? errorMessage;

  const OcrResult({
    this.brandText,
    this.productNameText,
    this.rawText = '',
    this.success = false,
    this.errorMessage,
  });

  String? get suggestedItemName {
    final brand = brandText?.trim();
    final productName = productNameText?.trim();
    final hasBrand = brand != null && brand.isNotEmpty;
    final hasProductName = productName != null && productName.isNotEmpty;

    if (hasBrand && hasProductName) {
      return '$brand — $productName';
    }
    if (hasBrand) return brand;
    if (hasProductName) return productName;
    return null;
  }

  factory OcrResult.failure(String message) => OcrResult(
        errorMessage: message,
        success: false,
      );
}

/// Service wrapping Google ML Kit Text Recognition.
/// Supports Latin (Indonesian, English) and Japanese (Kanji, Hiragana, Katakana).
///
/// Target fields (per annotation_guidelines):
///   - brand_text: visible brand on product/packaging
///   - product_name_text: visible product name
///
/// Non-target (filtered out):
///   - Prices, discounts, watermarks, ratings, decorative text
class OcrService {
  OcrService._();
  static final OcrService instance = OcrService._();

  static final _pricePattern = RegExp(
    r'(¥|Rp\.?|USD|\$|￥)\s*[\d.,]+|[\d.,]+\s*(円|yen|rupiah)',
    caseSensitive: false,
  );
  static final _numberOnlyPattern = RegExp(r'^\d[\d.,\s]*$');
  static final _watermarkPattern = RegExp(
    r'@\w+|www\.\w+|\.com|\.co\.jp|follow|subscribe|shopee|tokopedia|lazada|tiktok',
    caseSensitive: false,
  );
  static final _discountPattern = RegExp(
    r'\d+%\s*(off|diskon|discount)|sale|promo|voucher|cashback|cod|free\s*ongkir|gratis',
    caseSensitive: false,
  );

  /// Process image with both Latin and Japanese text recognizers.
  Future<OcrResult> recognizeText(File imageFile) async {
    final inputImage = InputImage.fromFile(imageFile);

    try {
      final latinRecognizer =
          TextRecognizer(script: TextRecognitionScript.latin);
      late final RecognizedText latinResult;
      try {
        latinResult = await latinRecognizer.processImage(inputImage);
      } finally {
        await latinRecognizer.close();
      }

      final japaneseRecognizer =
          TextRecognizer(script: TextRecognitionScript.japanese);
      late final RecognizedText japaneseResult;
      try {
        japaneseResult = await japaneseRecognizer.processImage(inputImage);
      } finally {
        await japaneseRecognizer.close();
      }

      final allBlocks = <_TextBlockInfo>[];

      for (final block in latinResult.blocks) {
        for (final line in block.lines) {
          allBlocks.add(_TextBlockInfo(
            text: line.text,
            script: 'latin',
            boundingBox: line.boundingBox,
          ));
        }
      }

      for (final block in japaneseResult.blocks) {
        for (final line in block.lines) {
          final isDuplicate = allBlocks.any(
            (b) =>
                b.text.trim().toLowerCase() == line.text.trim().toLowerCase(),
          );
          if (!isDuplicate) {
            allBlocks.add(_TextBlockInfo(
              text: line.text,
              script: 'japanese',
              boundingBox: line.boundingBox,
            ));
          }
        }
      }

      if (allBlocks.isEmpty) {
        return const OcrResult(
          rawText: '',
          success: true,
        );
      }

      final filtered = allBlocks.where((b) => _isRelevantText(b.text)).toList();
      final rawText = allBlocks.map((b) => b.text).join('\n');

      String? brandText;
      String? productNameText;
      final brandCandidates = <String>[];
      final nameCandidates = <String>[];

      for (final block in filtered) {
        final text = block.text.trim();
        if (text.isEmpty) continue;

        if (_isBrandCandidate(text)) {
          brandCandidates.add(text);
        } else {
          nameCandidates.add(text);
        }
      }

      if (brandCandidates.isNotEmpty) {
        brandText = brandCandidates.first;
      }
      if (nameCandidates.isNotEmpty) {
        productNameText = nameCandidates.take(2).join(' ');
      }

      if (brandText == null && productNameText != null) {
        final words = productNameText.split(' ');
        if (words.length >= 2 && _isBrandCandidate(words.first)) {
          brandText = words.first;
          productNameText = words.sublist(1).join(' ');
        }
      }

      return OcrResult(
        brandText: brandText,
        productNameText: productNameText,
        rawText: rawText,
        success: true,
      );
    } catch (e) {
      debugPrint('[OcrService] Error: $e');
      return OcrResult.failure('OCR gagal: ${e.toString()}');
    }
  }

  bool _isRelevantText(String text) {
    final trimmed = text.trim();
    if (trimmed.length < 2) return false;
    if (_pricePattern.hasMatch(trimmed)) return false;
    if (_numberOnlyPattern.hasMatch(trimmed)) return false;
    if (_watermarkPattern.hasMatch(trimmed)) return false;
    if (_discountPattern.hasMatch(trimmed)) return false;
    return true;
  }

  bool _isBrandCandidate(String text) {
    final trimmed = text.trim();
    if (trimmed == trimmed.toUpperCase() &&
        trimmed.split(' ').length <= 3 &&
        trimmed.length <= 30) {
      return true;
    }
    if (!trimmed.contains(' ') &&
        trimmed.length <= 20 &&
        trimmed[0] == trimmed[0].toUpperCase()) {
      return true;
    }
    return false;
  }
}

class _TextBlockInfo {
  final String text;
  final String script;
  final Rect? boundingBox;

  _TextBlockInfo({
    required this.text,
    required this.script,
    this.boundingBox,
  });
}
