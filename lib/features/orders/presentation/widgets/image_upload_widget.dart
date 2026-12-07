import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_typography.dart';
import '../../../../core/services/storage_service.dart';

class ImageUploadWidget extends StatefulWidget {
  final File? selectedImage;
  final ValueChanged<File?> onImageChanged;
  final bool useFullResolution;

  const ImageUploadWidget({
    super.key,
    required this.selectedImage,
    required this.onImageChanged,
    this.useFullResolution = true,
  });

  @override
  State<ImageUploadWidget> createState() => _ImageUploadWidgetState();
}

class _ImageUploadWidgetState extends State<ImageUploadWidget> {
  final StorageService _storageService = StorageService();

  Future<void> _pickImage(bool fromCamera) async {
    try {
      final File? file;
      if (widget.useFullResolution) {
        file = fromCamera
            ? await _storageService.pickFullResolutionFromCamera()
            : await _storageService.pickFullResolutionFromGallery();
      } else {
        file = fromCamera
            ? await _storageService.pickFromCamera()
            : await _storageService.pickFromGallery();
      }

      if (file != null) {
        widget.onImageChanged(file);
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

  void _showPickerModal() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Pilih Sumber Foto Bukti', style: AppTypography.titleLarge),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: AppColors.primary),
                title: Text('Ambil dari Kamera', style: AppTypography.bodyMedium),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(true);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: AppColors.primary),
                title: Text('Pilih dari Galeri Foto', style: AppTypography.bodyMedium),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickImage(false);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.selectedImage != null) {
      return Container(
        height: 160,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.border),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: AppDimensions.borderRadiusMd,
              child: Image.file(
                widget.selectedImage!,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: Colors.black.withValues(alpha: 0.6),
                    child: IconButton(
                      icon: const Icon(Icons.edit, size: 16, color: Colors.white),
                      onPressed: _showPickerModal,
                      padding: EdgeInsets.zero,
                    ),
                  ),
                  const SizedBox(width: 8),
                  CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.danger.withValues(alpha: 0.85),
                    child: IconButton(
                      icon: const Icon(Icons.delete_outline, size: 16, color: Colors.white),
                      onPressed: () => widget.onImageChanged(null),
                      padding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return InkWell(
      onTap: _showPickerModal,
      borderRadius: AppDimensions.borderRadiusMd,
      child: Container(
        height: 110,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppDimensions.borderRadiusMd,
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 24),
            ),
            const SizedBox(height: 8),
            Text(
              'Upload Foto / Screenshot Barang',
              style: AppTypography.labelMedium.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: 2),
            Text(
              'Mendukung Kamera & Galeri',
              style: AppTypography.caption,
            ),
          ],
        ),
      ),
    );
  }
}
