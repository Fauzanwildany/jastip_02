import 'dart:io';
// ignore: unnecessary_import
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../errors/app_exceptions.dart';
import 'supabase_service.dart';

/// Service for picking, compressing, and uploading order proof screenshots to Supabase Storage.
class StorageService {
  final ImagePicker _picker = ImagePicker();
  static const String bucketName = 'order-screenshots';

  /// Pick image from camera.
  Future<File?> pickFromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (photo != null) return File(photo.path);
      return null;
    } catch (e) {
      debugPrint('[StorageService] Error picking from camera: $e');
      throw const AppException('Gagal membuka kamera perangkat.');
    }
  }

  /// Pick image from gallery.
  Future<File?> pickFromGallery() async {
    try {
      final XFile? photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (photo != null) return File(photo.path);
      return null;
    } catch (e) {
      debugPrint('[StorageService] Error picking from gallery: $e');
      throw const AppException('Gagal membuka galeri foto.');
    }
  }

  /// Pick image at full resolution from camera for AI processing.
  Future<File?> pickFullResolutionFromCamera() async {
    try {
      final XFile? photo = await _picker.pickImage(source: ImageSource.camera);
      if (photo != null) return File(photo.path);
      return null;
    } catch (e) {
      debugPrint('[StorageService] Error picking full-res from camera: $e');
      throw const AppException('Gagal membuka kamera perangkat.');
    }
  }

  /// Pick image at full resolution from gallery for AI processing.
  Future<File?> pickFullResolutionFromGallery() async {
    try {
      final XFile? photo = await _picker.pickImage(source: ImageSource.gallery);
      if (photo != null) return File(photo.path);
      return null;
    } catch (e) {
      debugPrint('[StorageService] Error picking full-res from gallery: $e');
      throw const AppException('Gagal membuka galeri foto.');
    }
  }

  /// Compresses the image file before network upload.
  Future<Uint8List> compressImage(File file) async {
    try {
      final Uint8List? result = await FlutterImageCompress.compressWithFile(
        file.absolute.path,
        minWidth: 1080,
        minHeight: 1080,
        quality: 80,
        format: CompressFormat.jpeg,
      );
      if (result != null) return result;
      return await file.readAsBytes();
    } catch (e) {
      debugPrint('[StorageService] Compression error, using original bytes: $e');
      return await file.readAsBytes();
    }
  }

  /// Uploads screenshot to Supabase Storage and returns the public download URL.
  Future<String> uploadOrderScreenshot({
    required File file,
    required String tripId,
  }) async {
    if (!SupabaseService.instance.isInitialized) {
      // In offline/preview mode, return local file URI or placeholder
      debugPrint('[StorageService] Offline mode: using local file path as reference.');
      return file.path;
    }

    try {
      final compressedBytes = await compressImage(file);
      final uniqueFileName = 'trip_${tripId}_${DateTime.now().millisecondsSinceEpoch}_${const Uuid().v4().substring(0, 8)}.jpg';
      final path = '$tripId/$uniqueFileName';

      await SupabaseService.instance.client.storage
          .from(bucketName)
          .uploadBinary(
            path,
            compressedBytes,
          );

      final publicUrl = SupabaseService.instance.client.storage
          .from(bucketName)
          .getPublicUrl(path);

      return publicUrl;
    } catch (e) {
      debugPrint('[StorageService] Upload failed: $e');
      throw StorageUploadException('Gagal mengunggah foto ke storage: ${e.toString()}');
    }
  }
}
