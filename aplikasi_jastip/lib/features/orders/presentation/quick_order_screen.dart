import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/router/route_names.dart';
import '../../../core/services/image_classifier_service.dart';
import '../../../core/services/ocr_service.dart';
import '../../../core/services/ocr_translation_service.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/models/customer_model.dart';
import '../../../shared/models/trip_model.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/trip_selector_button.dart';
import '../../customers/presentation/customer_autocomplete_widget.dart';
import '../../trips/presentation/trip_controller.dart';
import 'order_controller.dart';
import 'widgets/image_upload_widget.dart';
import 'widgets/ocr_result_card.dart';
import 'widgets/ocr_scan_button.dart';
import 'widgets/risk_level_selector.dart';

class QuickOrderScreen extends ConsumerStatefulWidget {
  const QuickOrderScreen({super.key});

  @override
  ConsumerState<QuickOrderScreen> createState() => _QuickOrderScreenState();
}

class _QuickOrderScreenState extends ConsumerState<QuickOrderScreen> {
  final _formKey = GlobalKey<FormState>();

  CustomerModel? _selectedCustomer;
  File? _selectedImage;
  String _selectedRiskLevel = 'Normal';
  final DateTime _liveDate = DateTime.now();

  bool _isScanningOcr = false;
  bool _isClassifyingImage = false;
  bool _categoryManuallyEdited = false;
  String? _classificationError;
  double? _classificationConfidence;
  String? _ocrOriginalText;
  String? _ocrTranslatedText;
  bool _isCheckingOcrLanguage = false;
  bool _ocrTextIsJapanese = false;
  String? _ocrTranslationError;

  final _itemNameController = TextEditingController();
  final _categoryController = TextEditingController();
  final _basePriceController = TextEditingController();
  final _itemWeightController = TextEditingController();
  final _notesController = TextEditingController();

  final FocusNode _itemFocusNode = FocusNode();

  @override
  void dispose() {
    _itemNameController.dispose();
    _categoryController.dispose();
    _basePriceController.dispose();
    _itemWeightController.dispose();
    _notesController.dispose();
    _itemFocusNode.dispose();
    super.dispose();
  }

  void _resetFormForNextOrder() {
    _itemNameController.clear();
    _categoryController.clear();
    _basePriceController.clear();
    _itemWeightController.clear();
    _notesController.clear();
    setState(() {
      _selectedImage = null;
      _isScanningOcr = false;
      _isClassifyingImage = false;
      _categoryManuallyEdited = false;
      _classificationError = null;
      _classificationConfidence = null;
      _ocrOriginalText = null;
      _ocrTranslatedText = null;
      _isCheckingOcrLanguage = false;
      _ocrTextIsJapanese = false;
      _ocrTranslationError = null;
      _selectedRiskLevel = 'Normal';
      // keep customer selected if admin wants to enter another item for the same customer
    });
    _itemFocusNode.requestFocus();
  }

  void _onImageChanged(File? image) {
    setState(() {
      _selectedImage = image;
      _categoryController.clear();
      _categoryManuallyEdited = false;
      _isClassifyingImage = image != null;
      _classificationError = null;
      _classificationConfidence = null;
      _ocrOriginalText = null;
      _ocrTranslatedText = null;
      _isCheckingOcrLanguage = false;
      _ocrTextIsJapanese = false;
      _ocrTranslationError = null;
    });

    if (image != null) {
      unawaited(_classifyImage(image));
    }
  }

  Future<void> _classifyImage(File image) async {
    try {
      final result = await ImageClassifierService.instance.classifyImage(image);
      if (!mounted || _selectedImage?.path != image.path) return;

      setState(() {
        _isClassifyingImage = false;
        if (result.success && result.categoryLabel != null) {
          _classificationConfidence = result.confidence;
          if (!_categoryManuallyEdited) {
            _categoryController.text = result.categoryLabel!;
          }
        } else {
          _classificationConfidence = null;
          _classificationError =
              result.errorMessage ?? 'Kategori tidak dapat diprediksi.';
        }
      });
    } catch (e) {
      if (!mounted || _selectedImage?.path != image.path) return;
      setState(() {
        _isClassifyingImage = false;
        _classificationConfidence = null;
        _classificationError = 'Klasifikasi gambar gagal: $e';
      });
    }
  }

  Future<void> _scanImageWithOcr() async {
    final image = _selectedImage;
    if (image == null || _isScanningOcr) return;

    setState(() {
      _isScanningOcr = true;
      _ocrOriginalText = null;
      _ocrTranslatedText = null;
      _isCheckingOcrLanguage = false;
      _ocrTextIsJapanese = false;
      _ocrTranslationError = null;
    });

    try {
      final ocr = await OcrService.instance.recognizeText(image);
      if (!mounted) return;

      if (!ocr.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(ocr.errorMessage ?? 'Gagal membaca teks dari foto.'),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }

      final originalText = ocr.rawText.trim();
      if (originalText.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak ada teks yang terbaca pada foto.'),
            backgroundColor: AppColors.warning,
          ),
        );
        return;
      }

      setState(() {
        _ocrOriginalText = originalText;
        _isCheckingOcrLanguage = true;
      });

      final itemName = ocr.suggestedItemName;
      if (itemName != null) {
        _itemNameController.text = itemName;
      }

      try {
        final translation =
            await OcrTranslationService.instance.translateIfJapanese(
          originalText,
        );
        if (!mounted) return;
        setState(() {
          _ocrTextIsJapanese = translation.isJapanese;
          _ocrTranslatedText = translation.translatedText;
          _isCheckingOcrLanguage = false;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _isCheckingOcrLanguage = false;
          _ocrTranslationError = e.toString();
        });
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            itemName == null
                ? 'Teks OCR berhasil dibaca. Isi Nama Barang secara manual.'
                : 'OCR mengisi Nama Barang dari teks asli. Periksa hasil OCR.',
          ),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Gagal memindai gambar: $e. Silakan isi Nama Barang secara manual.'),
          backgroundColor: AppColors.warning,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isScanningOcr = false;
        });
      }
    }
  }

  Future<void> _copyOcrText(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label berhasil disalin.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _useOcrTranslation() {
    final translation = _ocrTranslatedText;
    if (translation == null) return;

    _itemNameController.text = translation;
    _itemFocusNode.requestFocus();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Terjemahan disalin ke Nama Barang. Silakan periksa.'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _submitOrder(TripModel activeTrip) async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih atau cari pelanggan terlebih dahulu.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final basePrice = CurrencyFormatter.parse(_basePriceController.text);
    final itemWeight = double.tryParse(
      _itemWeightController.text.trim().replaceAll(',', '.'),
    );

    try {
      final saved =
          await ref.read(orderControllerProvider.notifier).createQuickOrder(
                tripId: activeTrip.id,
                customerId: _selectedCustomer!.id,
                itemName: _itemNameController.text.trim(),
                category: _categoryController.text.trim().isEmpty
                    ? null
                    : _categoryController.text.trim(),
                basePrice: basePrice,
                serviceFee: 0,
                itemWeightKg: itemWeight,
                riskLevel: _selectedRiskLevel,
                notes: _notesController.text.trim().isEmpty
                    ? null
                    : _notesController.text.trim(),
                liveDate: _liveDate,
                screenshotFile: _selectedImage,
              );

      if (mounted && saved != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pesanan "${saved.itemName}" berhasil dicatat!',
                    style: AppTypography.bodySmall.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );

        _resetFormForNextOrder();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedTripAsync = ref.watch(selectedTripProvider);
    final allTripsAsync = ref.watch(allTripsProvider);
    final orderState = ref.watch(orderControllerProvider);
    final isSaving = ref.watch(orderControllerProvider.notifier).isSaving;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick Order Entry'),
        actions: [
          IconButton(
            tooltip: 'Data Pelanggan',
            icon: const Icon(Icons.people_outline, color: AppColors.primary),
            onPressed: () => context.push(RouteNames.customers),
          ),
          IconButton(
            tooltip: 'Reset Form',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() {
                _selectedCustomer = null;
                _resetFormForNextOrder();
              });
            },
          ),
        ],
      ),
      body: selectedTripAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Gagal memuat trip: $err')),
        data: (trip) {
          if (trip == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flight_takeoff,
                        size: 48, color: AppColors.textMuted),
                    const SizedBox(height: 16),
                    Text('Belum ada trip aktif',
                        style: AppTypography.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      'Silakan buat atau pilih trip terlebih dahulu di menu Dashboard.',
                      style: AppTypography.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          final trips = allTripsAsync.valueOrNull ?? <TripModel>[];

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Active Trip Banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: AppDimensions.borderRadiusMd,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.flight_takeoff_rounded,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(trip.tripName,
                                  style: AppTypography.titleMedium),
                              Text(
                                '${trip.destination} • ${DateFormatter.formatRange(trip.startDate, trip.endDate)}',
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'LIVE MODE',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (trips.length > 1) ...[
                    Align(
                      alignment: Alignment.centerRight,
                      child: TripSelectorButton(
                        trips: trips,
                        selectedTrip: trip,
                        onSelected: (selectedTrip) {
                          ref
                              .read(selectedTripProvider.notifier)
                              .selectTrip(selectedTrip);
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 16),

                  // Section 1: Data Pemesan (Customer Search)
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '1',
                          style: AppTypography.labelSmall
                              .copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Data Pemesan (Customer)',
                          style: AppTypography.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  CustomerAutocompleteWidget(
                    selectedCustomer: _selectedCustomer,
                    onCustomerSelected: (cust) =>
                        setState(() => _selectedCustomer = cust),
                  ),
                  const SizedBox(height: 20),

                  // Section 2: Screenshot / Foto Barang
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '2',
                          style: AppTypography.labelSmall
                              .copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Foto / Screenshot Bukti',
                          style: AppTypography.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ImageUploadWidget(
                    selectedImage: _selectedImage,
                    onImageChanged: _onImageChanged,
                    useFullResolution: false,
                  ),
                  if (_isClassifyingImage) ...[
                    const SizedBox(height: 8),
                    const LinearProgressIndicator(),
                    const SizedBox(height: 6),
                    Text(
                      'MobileNetV3 sedang memprediksi kategori barang...',
                      style: AppTypography.caption,
                    ),
                  ] else if (_classificationError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Kategori otomatis gagal: $_classificationError '
                      'Silakan isi kategori secara manual.',
                      style: AppTypography.caption
                          .copyWith(color: AppColors.warning),
                    ),
                  ] else if (_classificationConfidence != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Saran MobileNetV3 dengan keyakinan '
                      '${(_classificationConfidence! * 100).toStringAsFixed(0)}%. '
                      'Periksa kategori sebelum menyimpan.',
                      style: AppTypography.caption,
                    ),
                  ],
                  if (_selectedImage != null) ...[
                    const SizedBox(height: 10),
                    OcrScanButton(
                      isScanning: _isScanningOcr,
                      onPressed: _scanImageWithOcr,
                    ),
                  ],
                  if (_ocrOriginalText != null) ...[
                    const SizedBox(height: 10),
                    OcrResultCard(
                      originalText: _ocrOriginalText!,
                      isCheckingLanguage: _isCheckingOcrLanguage,
                      isJapanese: _ocrTextIsJapanese,
                      translatedText: _ocrTranslatedText,
                      translationError: _ocrTranslationError,
                      onCopyOriginal: () => _copyOcrText(
                        _ocrOriginalText!,
                        'Teks asli',
                      ),
                      onCopyTranslation: _ocrTranslatedText == null
                          ? null
                          : () => _copyOcrText(
                                _ocrTranslatedText!,
                                'Terjemahan',
                              ),
                      onUseTranslation: _ocrTranslatedText == null
                          ? null
                          : _useOcrTranslation,
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Section 3: Detail Barang
                  Row(
                    children: [
                      Container(
                        width: 24,
                        height: 24,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '3',
                          style: AppTypography.labelSmall
                              .copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('Rincian Barang Titipan',
                          style: AppTypography.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Item Name
                  AppTextField(
                    label: 'Nama Barang',
                    hint: 'contoh: Tas Coach Signature Canvas Khaki',
                    controller: _itemNameController,
                    focusNode: _itemFocusNode,
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Nama barang wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 14),

                  AppTextField(
                    label: 'Kategori Barang',
                    hint: 'Otomatis dari foto, dapat dikoreksi',
                    controller: _categoryController,
                    onChanged: (_) => _categoryManuallyEdited = true,
                    suffixIcon: const Icon(Icons.category_outlined),
                  ),
                  const SizedBox(height: 14),

                  AppTextField(
                    label: 'Harga Barang (Rp)',
                    hint: '1.500.000',
                    controller: _basePriceController,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Harga barang wajib diisi';
                      }
                      if (CurrencyFormatter.parse(v) < 0) {
                        return 'Harga tidak valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Berat Barang (kg)',
                    hint: 'contoh: 0,5',
                    controller: _itemWeightController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final weight =
                          double.tryParse(value.trim().replaceAll(',', '.'));
                      if (weight == null || weight < 0) {
                        return 'Masukkan berat yang valid';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Risk Level Chips
                  RiskLevelSelector(
                    selectedRiskLevel: _selectedRiskLevel,
                    onSelected: (level) =>
                        setState(() => _selectedRiskLevel = level),
                  ),
                  const SizedBox(height: 14),

                  // Notes
                  AppTextField(
                    label: 'Catatan Khusus (Warna, Ukuran, Lokasi)',
                    hint: 'contoh: Size 38, minta struk asli & paper bag',
                    controller: _notesController,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 24),

                  // Submit Button
                  AppButton(
                    label: 'Simpan Pesanan (Quick Save)',
                    icon: Icons.check_circle_outline,
                    isLoading: isSaving || orderState.isLoading,
                    onPressed: () => _submitOrder(trip),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
