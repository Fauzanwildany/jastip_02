import 'package:intl/intl.dart';

/// Formatter utility for Indonesian Rupiah (IDR).
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp',
    decimalDigits: 0,
  );

  static final NumberFormat _numberFormat = NumberFormat.decimalPattern('id_ID');

  /// Formats a numeric value to Rupiah string (e.g. Rp1.500.000).
  static String format(num? amount) {
    if (amount == null) return 'Rp0';
    return _currencyFormat.format(amount).replaceAll('Rp ', 'Rp');
  }

  /// Formats a numeric value with standard Indonesian separators (e.g. 1.500.000).
  static String formatNumber(num? amount) {
    if (amount == null) return '0';
    return _numberFormat.format(amount);
  }

  /// Parses a string (with or without separators/currency prefix) into a double.
  static double parse(String? value) {
    if (value == null || value.trim().isEmpty) return 0.0;
    final cleaned = value.replaceAll(RegExp(r'[^0-9]'), '');
    return double.tryParse(cleaned) ?? 0.0;
  }
}
