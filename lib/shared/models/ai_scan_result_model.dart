/// Data class representing the result of AI-powered image scanning,
/// combining OCR text recognition and TFLite image classification.
class AiScanResult {
  final String? brandText;
  final String? productNameText;
  final String rawOcrText;
  final String? categoryId;
  final String? categoryLabel;
  final String? subcategoryId;
  final String? subcategoryLabel;
  final String? productTypeId;
  final String? productTypeLabel;
  final Map<String, String> visualAttributes;
  final double classificationConfidence;
  final bool ocrSuccess;
  final bool classificationSuccess;
  final bool isPlaceholderClassification;

  const AiScanResult({
    this.brandText,
    this.productNameText,
    required this.rawOcrText,
    this.categoryId,
    this.categoryLabel,
    this.subcategoryId,
    this.subcategoryLabel,
    this.productTypeId,
    this.productTypeLabel,
    this.visualAttributes = const {},
    this.classificationConfidence = 0.0,
    this.ocrSuccess = false,
    this.classificationSuccess = false,
    this.isPlaceholderClassification = false,
  });

  /// Combines brandText and productNameText into a suggested item name.
  /// - If both exist: "BrandName — ProductName"
  /// - If only one exists: returns that one
  /// - If neither exists: returns null
  String? get suggestedItemName {
    final hasBrand = brandText != null && brandText!.trim().isNotEmpty;
    final hasProduct = productNameText != null && productNameText!.trim().isNotEmpty;

    if (hasBrand && hasProduct) {
      return '${brandText!.trim()} — ${productNameText!.trim()}';
    } else if (hasBrand) {
      return brandText!.trim();
    } else if (hasProduct) {
      return productNameText!.trim();
    }
    return null;
  }

  /// Builds a human-readable notes string from classification results.
  /// Example output:
  /// ```
  /// [Kategori] Fashion dan Aksesori > Atasan > Kaos lengan pendek
  /// [Warna] hitam | [Pola] graphic_print
  /// ```
  String? get suggestedNotes {
    if (!classificationSuccess) return null;

    final buffer = StringBuffer();

    // Category hierarchy line
    if (categoryLabel != null) {
      buffer.write('[Kategori] $categoryLabel');
      if (subcategoryLabel != null) {
        buffer.write(' > $subcategoryLabel');
      }
      if (productTypeLabel != null) {
        buffer.write(' > $productTypeLabel');
      }
    }

    // Visual attributes line
    if (visualAttributes.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.write('\n');

      final parts = visualAttributes.entries.map((e) {
        final label = _attributeKeyToLabel(e.key);
        return '[$label] ${e.value}';
      }).toList();

      buffer.write(parts.join(' | '));
    }

    final result = buffer.toString();
    return result.isEmpty ? null : result;
  }

  /// Maps internal attribute keys to Indonesian display labels.
  static String _attributeKeyToLabel(String key) {
    const mapping = {
      'dominant_color': 'Warna',
      'pattern': 'Pola',
      'material': 'Bahan',
      'style': 'Gaya',
    };
    return mapping[key] ?? key;
  }

  @override
  String toString() {
    return 'AiScanResult('
        'suggestedItemName: $suggestedItemName, '
        'categoryId: $categoryId, '
        'ocrSuccess: $ocrSuccess, '
        'classificationSuccess: $classificationSuccess, '
        'confidence: ${classificationConfidence.toStringAsFixed(2)}'
        ')';
  }
}
