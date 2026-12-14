/// Phone number sanitation and validation utility for WhatsApp intents.
class PhoneFormatter {
  PhoneFormatter._();

  /// Formats any Indonesian phone number string into WhatsApp international format.
  /// Example: '0812-3456-7890' -> '6281234567890'
  /// Example: '+62 812 3456 7890' -> '6281234567890'
  /// Example: '81234567890' -> '6281234567890'
  static String toWhatsAppFormat(String phoneNumber) {
    if (phoneNumber.trim().isEmpty) return '';

    // Remove all non-digit characters
    String digits = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');

    if (digits.startsWith('0')) {
      digits = '62${digits.substring(1)}';
    } else if (digits.startsWith('62')) {
      // Already starts with 62
    } else if (digits.startsWith('8')) {
      digits = '62$digits';
    }

    return digits;
  }

  /// Formats phone number for display e.g. '0812-3456-7890'
  static String toDisplayFormat(String phoneNumber) {
    String digits = phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.startsWith('62')) {
      digits = '0${digits.substring(2)}';
    }
    if (digits.length >= 10) {
      if (digits.length == 10) {
        return '${digits.substring(0, 4)}-${digits.substring(4, 7)}-${digits.substring(7)}';
      } else if (digits.length == 11) {
        return '${digits.substring(0, 4)}-${digits.substring(4, 7)}-${digits.substring(7)}';
      } else {
        return '${digits.substring(0, 4)}-${digits.substring(4, 8)}-${digits.substring(8)}';
      }
    }
    return phoneNumber;
  }

  /// Validates whether a phone number is a valid Indonesian mobile number.
  static bool isValidIndonesianPhone(String phoneNumber) {
    final clean = toWhatsAppFormat(phoneNumber);
    // Indonesian mobile numbers in international format typically have 11 to 14 digits (628xxxxxxxx)
    return RegExp(r'^628[1-9][0-9]{7,11}$').hasMatch(clean);
  }
}
