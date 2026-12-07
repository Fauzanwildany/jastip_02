import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import '../errors/app_exceptions.dart';
import '../utils/phone_formatter.dart';

/// Service responsible for WhatsApp URL intent generation and launching.
class WhatsAppService {
  WhatsAppService._();

  static final WhatsAppService instance = WhatsAppService._();

  /// Launches WhatsApp with the formatted bill pre-filled.
  /// Never sends automatically; opens WhatsApp chat with the text ready for admin review.
  Future<bool> sendBillingMessage({
    required String phoneNumber,
    required String messageText,
  }) async {
    final cleanPhone = PhoneFormatter.toWhatsAppFormat(phoneNumber);

    if (cleanPhone.isEmpty) {
      throw const ValidationException('Nomor WhatsApp pelanggan tidak valid atau kosong.');
    }

    if (!PhoneFormatter.isValidIndonesianPhone(phoneNumber)) {
      debugPrint('[WhatsAppService] Warning: Nomor mungkin tidak mengikuti format standar nomor Indonesia: $cleanPhone');
    }

    // Encode message text for URL safety
    final encodedMessage = Uri.encodeComponent(messageText);

    // Primary: direct WhatsApp web/app universal link
    final Uri waUri = Uri.parse('https://wa.me/$cleanPhone?text=$encodedMessage');

    // Secondary fallback scheme: whatsapp://send?phone=...&text=...
    final Uri waAppUri = Uri.parse('whatsapp://send?phone=$cleanPhone&text=$encodedMessage');

    try {
      if (await canLaunchUrl(waUri)) {
        return await launchUrl(waUri, mode: LaunchMode.externalApplication);
      } else if (await canLaunchUrl(waAppUri)) {
        return await launchUrl(waAppUri, mode: LaunchMode.externalApplication);
      } else {
        // Fallback: try opening in default browser
        return await launchUrl(waUri, mode: LaunchMode.platformDefault);
      }
    } catch (e) {
      debugPrint('[WhatsAppService] Error launching WhatsApp intent: $e');
      throw AppException('Tidak dapat membuka WhatsApp. Pastikan aplikasi WhatsApp terinstal di perangkat ini: ${e.toString()}');
    }
  }
}
