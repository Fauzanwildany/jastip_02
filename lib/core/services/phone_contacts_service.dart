import 'package:flutter/services.dart';

class PhoneContactSuggestion {
  final String name;
  final String phoneNumber;

  const PhoneContactSuggestion({
    required this.name,
    required this.phoneNumber,
  });
}

class PhoneContactsService {
  PhoneContactsService._();

  static const MethodChannel _channel = MethodChannel('jastip_admin/contacts');

  static Future<List<PhoneContactSuggestion>> getContacts() async {
    final response = await _channel.invokeMethod<List<dynamic>>('contacts.get');
    return (response ?? const [])
        .whereType<Map<dynamic, dynamic>>()
        .map((row) {
          return PhoneContactSuggestion(
            name: row['name']?.toString() ?? '',
            phoneNumber: row['phoneNumber']?.toString() ?? '',
          );
        })
        .where((contact) => contact.phoneNumber.trim().isNotEmpty)
        .toList();
  }
}
