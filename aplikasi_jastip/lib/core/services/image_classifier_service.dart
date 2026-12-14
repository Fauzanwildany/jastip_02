import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

/// Data class for classification results.
class ClassificationResult {
  final String? categoryId;
  final String? categoryLabel;
  final String? subcategoryId;
  final String? subcategoryLabel;
  final String? productTypeId;
  final String? productTypeLabel;
  final Map<String, String> visualAttributes;
  final double confidence;
  final bool success;
  final String? errorMessage;
  final bool isPlaceholder;

  const ClassificationResult({
    this.categoryId,
    this.categoryLabel,
    this.subcategoryId,
    this.subcategoryLabel,
    this.productTypeId,
    this.productTypeLabel,
    this.visualAttributes = const {},
    this.confidence = 0.0,
    this.success = false,
    this.errorMessage,
    this.isPlaceholder = false,
  });

  factory ClassificationResult.placeholder() => const ClassificationResult(
        categoryId: 'other_unclassified',
        categoryLabel: 'Lainnya/Belum Diklasifikasikan',
        subcategoryId: 'other_product',
        subcategoryLabel: 'Produk Lainnya',
        productTypeId: 'unclassified_product',
        productTypeLabel: 'Belum terklasifikasi',
        confidence: 0.0,
        success: true,
        isPlaceholder: true,
      );

  factory ClassificationResult.failure(String message) =>
      ClassificationResult(
        errorMessage: message,
        success: false,
      );
}

/// Service wrapping TFLite for MobileNetV3 on-device inference.
///
/// Predicts: category, subcategory, product_type, and visual attributes.
/// Non-target: price, size, weight (remain manual).
///
/// When the custom model is not yet available, returns a placeholder
/// result so the app still functions.
class ImageClassifierService {
  ImageClassifierService._();
  static final ImageClassifierService instance = ImageClassifierService._();

  Interpreter? _interpreter;
  List<Map<String, dynamic>>? _labels;
  bool _isInitialized = false;
  bool _modelAvailable = false;

  static const String _labelsPath = 'assets/ml/taxonomy_labels.json';
  static const int _inputSize = 224;

  /// Initialize the classifier. Safe to call multiple times.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      final labelsJson = await rootBundle.loadString(_labelsPath);
      final labelsData = json.decode(labelsJson) as Map<String, dynamic>;
      _labels = (labelsData['labels'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

      try {
        _interpreter =
            await Interpreter.fromAsset('ml/mobilenetv3_jastip.tflite');
        _modelAvailable = true;
        debugPrint(
            '[ImageClassifier] Model loaded. Classes: ${_labels!.length}');
      } catch (e) {
        debugPrint(
            '[ImageClassifier] Model not available, placeholder mode: $e');
        _modelAvailable = false;
      }

      _isInitialized = true;
    } catch (e) {
      debugPrint('[ImageClassifier] Init failed: $e');
      _isInitialized = true;
      _modelAvailable = false;
    }
  }

  /// Classify an image file. Returns placeholder when model is unavailable.
  Future<ClassificationResult> classifyImage(File imageFile) async {
    await initialize();

    if (!_modelAvailable || _interpreter == null || _labels == null) {
      debugPrint('[ImageClassifier] Placeholder result (no model)');
      return ClassificationResult.placeholder();
    }

    try {
      final bytes = await imageFile.readAsBytes();
      final codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: _inputSize,
        targetHeight: _inputSize,
      );
      final frame = await codec.getNextFrame();
      final image = frame.image;

      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) {
        return ClassificationResult.failure('Gagal memproses gambar.');
      }

      // Normalize to [0, 1] float32 RGB
      final input = Float32List(_inputSize * _inputSize * 3);
      final rgba = byteData.buffer.asUint8List();
      for (int i = 0; i < _inputSize * _inputSize; i++) {
        input[i * 3] = rgba[i * 4] / 255.0;
        input[i * 3 + 1] = rgba[i * 4 + 1] / 255.0;
        input[i * 3 + 2] = rgba[i * 4 + 2] / 255.0;
      }

      final inputTensor = input.reshape([1, _inputSize, _inputSize, 3]);
      final output =
          List.filled(_labels!.length, 0.0).reshape([1, _labels!.length]);
      _interpreter!.run(inputTensor, output);

      final probabilities = (output[0] as List<double>);
      int maxIndex = 0;
      double maxProb = probabilities[0];
      for (int i = 1; i < probabilities.length; i++) {
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }

      if (maxIndex >= _labels!.length) {
        return ClassificationResult.placeholder();
      }

      final label = _labels![maxIndex];
      return ClassificationResult(
        categoryId: label['category_id'] as String?,
        categoryLabel: label['category_label'] as String?,
        subcategoryId: label['subcategory_id'] as String?,
        subcategoryLabel: label['subcategory_label'] as String?,
        productTypeId: label['product_type_id'] as String?,
        productTypeLabel: label['label'] as String?,
        confidence: maxProb,
        success: true,
        isPlaceholder: false,
      );
    } catch (e) {
      debugPrint('[ImageClassifier] Classification error: $e');
      return ClassificationResult.placeholder();
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _isInitialized = false;
  }
}
