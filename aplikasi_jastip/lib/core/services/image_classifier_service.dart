import 'dart:io';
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

  factory ClassificationResult.failure(String message) => ClassificationResult(
        errorMessage: message,
        success: false,
      );
}

/// Service wrapping the custom MobileNetV3 TFLite model for on-device inference.
class ImageClassifierService {
  ImageClassifierService._();
  static final ImageClassifierService instance = ImageClassifierService._();

  Interpreter? _interpreter;
  List<String>? _labels;
  bool _isInitialized = false;
  String? _initializationError;
  Future<void>? _initializationFuture;

  static const String _labelsPath = 'ml/labels.txt';
  static const String _modelPath = 'ml/mobilenetv3.tflite';
  static const int _inputSize = 224;
  static const Map<String, (String, String)> _categories = {
    'makanaminuman': ('food_beverage', 'Makanan dan Minuman'),
    'pakaian': ('clothing', 'Pakaian'),
    'sepatu': ('footwear', 'Sepatu'),
    'tas': ('bags', 'Tas'),
    'kosmetik': ('cosmetics', 'Kosmetik'),
  };

  /// Initialize the classifier. Safe to call multiple times.
  Future<void> initialize() {
    if (_isInitialized) return Future<void>.value();
    return _initializationFuture ??= _loadModel();
  }

  Future<void> _loadModel() async {
    try {
      final labelsJson = await rootBundle.loadString(_labelsPath);
      _labels = labelsJson
          .split(RegExp(r'\r?\n'))
          .map((label) => label.trim())
          .where((label) => label.isNotEmpty)
          .toList();
      if (_labels!.isEmpty) {
        throw StateError('Daftar label MobileNetV3 kosong.');
      }

      _interpreter = await Interpreter.fromAsset(_modelPath);
      final inputShape = _interpreter!.getInputTensor(0).shape;
      if (inputShape.length != 4 ||
          inputShape[1] != _inputSize ||
          inputShape[2] != _inputSize ||
          inputShape[3] != 3) {
        throw StateError('Bentuk input model tidak sesuai: $inputShape.');
      }

      final outputShape = _interpreter!.getOutputTensor(0).shape;
      if (outputShape.length != 2 || outputShape[1] != _labels!.length) {
        throw StateError(
          'Jumlah label (${_labels!.length}) tidak cocok dengan output model '
          '($outputShape).',
        );
      }

      debugPrint(
        '[ImageClassifier] MobileNetV3 loaded: ${_labels!.length} classes',
      );
      _isInitialized = true;
    } catch (e) {
      _interpreter?.close();
      _interpreter = null;
      _initializationError = e.toString();
      _isInitialized = true;
      debugPrint('[ImageClassifier] Init failed: $_initializationError');
    }
  }

  /// Classify an image file and return the most likely category.
  Future<ClassificationResult> classifyImage(File imageFile) async {
    await initialize();

    if (_initializationError != null ||
        _interpreter == null ||
        _labels == null) {
      return ClassificationResult.failure(
        'Model kategori tidak dapat dimuat: '
        '${_initializationError ?? 'model atau label tidak tersedia.'}',
      );
    }

    ui.Codec? codec;
    ui.Image? image;
    try {
      final bytes = await imageFile.readAsBytes();
      codec = await ui.instantiateImageCodec(
        bytes,
        targetWidth: _inputSize,
        targetHeight: _inputSize,
      );
      final frame = await codec.getNextFrame();
      image = frame.image;

      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) {
        return ClassificationResult.failure('Gagal memproses gambar.');
      }

      // The model's Rescaling layer converts RGB values from [0, 255] to [-1, 1].
      final input = Float32List(_inputSize * _inputSize * 3);
      final rgba = byteData.buffer.asUint8List();
      for (int i = 0; i < _inputSize * _inputSize; i++) {
        input[i * 3] = rgba[i * 4].toDouble();
        input[i * 3 + 1] = rgba[i * 4 + 1].toDouble();
        input[i * 3 + 2] = rgba[i * 4 + 2].toDouble();
      }

      final inputTensor = input.reshape([1, _inputSize, _inputSize, 3]);
      final output =
          List.filled(_labels!.length, 0.0).reshape([1, _labels!.length]);
      _interpreter!.run(inputTensor, output);

      final probabilities = List<double>.from(output[0] as List);
      int maxIndex = 0;
      double maxProb = probabilities[0];
      for (int i = 1; i < probabilities.length; i++) {
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }

      final label = _labels![maxIndex];
      final categoryKey =
          label.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
      final category = _categories[categoryKey];
      if (category == null) {
        return ClassificationResult.failure(
          'Label model "$label" belum memiliki pemetaan kategori.',
        );
      }

      return ClassificationResult(
        categoryId: category.$1,
        categoryLabel: category.$2,
        confidence: maxProb,
        success: true,
      );
    } catch (e) {
      debugPrint('[ImageClassifier] Classification error: $e');
      return ClassificationResult.failure('Klasifikasi gambar gagal: $e');
    } finally {
      image?.dispose();
      codec?.dispose();
    }
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
    _initializationError = null;
    _isInitialized = false;
    _initializationFuture = null;
  }
}
