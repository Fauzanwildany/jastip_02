import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../shared/models/order_model.dart';

enum ExportSyncState {
  neverExported,
  upToDate,
  outdated,
}

class SheetExportMapper {
  SheetExportMapper._();

  static const String ordersSheetTitle = 'Pesanan';

  static const List<String> headers = [
    'Tanggal',
    'Pelanggan',
    'Barang',
    'Harga Barang',
    'Biaya Jasa',
    'Total',
    'Berat (kg)',
    'Status',
    'Catatan',
  ];

  /// Sorts orders deterministically so row order and data hash are always consistent.
  static List<OrderModel> sortOrdersDeterministically(List<OrderModel> orders) {
    final sorted = List<OrderModel>.from(orders);
    sorted.sort((a, b) {
      final dateA = DateTime.utc(a.liveDate.year, a.liveDate.month, a.liveDate.day);
      final dateB = DateTime.utc(b.liveDate.year, b.liveDate.month, b.liveDate.day);
      final dateCmp = dateA.compareTo(dateB);
      if (dateCmp != 0) return dateCmp;

      final createdA = a.createdAt?.toUtc() ?? DateTime.utc(1970);
      final createdB = b.createdAt?.toUtc() ?? DateTime.utc(1970);
      final createdCmp = createdA.compareTo(createdB);
      if (createdCmp != 0) return createdCmp;

      return a.id.compareTo(b.id);
    });
    return sorted;
  }

  /// Computes a stable SHA-256 hash of the exported order data.
  static String computeOrdersHash(List<OrderModel> orders) {
    final sorted = sortOrdersDeterministically(orders);
    final canonicalRows = sorted.map((o) {
      return {
        'id': o.id,
        'live_date': formatIsoDate(o.liveDate),
        'customer_name': (o.customerName ?? '-').trim(),
        'item_name': o.itemName,
        'base_price': o.basePrice,
        'service_fee': o.serviceFee,
        'total_price': o.totalItemPrice,
        'item_weight_kg': o.itemWeightKg,
        'status': o.status,
        'notes': o.notes ?? '',
      };
    }).toList();

    final encoded = jsonEncode(canonicalRows);
    return sha256.convert(utf8.encode(encoded)).toString();
  }

  /// Determines export status by comparing current hash with stored hash.
  static ExportSyncState resolveSyncState({
    required String? storedHash,
    required String currentHash,
  }) {
    if (storedHash == null || storedHash.trim().isEmpty) {
      return ExportSyncState.neverExported;
    }
    if (storedHash == currentHash) {
      return ExportSyncState.upToDate;
    }
    return ExportSyncState.outdated;
  }

  /// Converts a DateTime to Google Sheets serial date number (epoch 1899-12-30).
  static int toSheetsDateSerial(DateTime date) {
    final utcDate = DateTime.utc(date.year, date.month, date.day);
    final epoch = DateTime.utc(1899, 12, 30);
    return utcDate.difference(epoch).inDays;
  }

  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
