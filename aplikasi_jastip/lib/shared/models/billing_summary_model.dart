import 'package:equatable/equatable.dart';
import '../../core/utils/currency_formatter.dart';
import 'customer_model.dart';
import 'order_model.dart';
import 'trip_model.dart';

/// Consolidated billing summary for a customer within a specific trip.
class BillingSummaryModel extends Equatable {
  final CustomerModel customer;
  final TripModel trip;
  final List<OrderModel> orders;
  final double finalWeight;
  final String packingStatus;

  const BillingSummaryModel({
    required this.customer,
    required this.trip,
    required this.orders,
    this.finalWeight = 0.0,
    this.packingStatus = 'Pending',
  });

  /// Subtotal Harga Modal = SUM(base_price)
  double get subtotalBasePrice =>
      orders.fold(0.0, (sum, item) => sum + item.basePrice);

  /// Subtotal Service Fee = SUM(service_fee)
  double get subtotalServiceFee =>
      orders.fold(0.0, (sum, item) => sum + item.serviceFee);

  /// Total Tagihan = Subtotal Harga Modal + Subtotal Service Fee
  double get totalTagihan => subtotalBasePrice + subtotalServiceFee;

  int get totalItems => orders.length;

  int get packedItemsCount => orders.where((item) => item.isPacked).length;

  bool get isFullyPacked => totalItems > 0 && packedItemsCount == totalItems;

  /// Formatted weight string e.g. "2,5 kg" or "0 kg"
  String get formattedWeight {
    if (finalWeight == 0) return '0 kg';
    final weightStr = finalWeight.toStringAsFixed(1).replaceAll('.', ',');
    return '$weightStr kg';
  }

  /// Generates the standard WhatsApp billing breakdown message.
  String generateWhatsAppMessage() {
    final buffer = StringBuffer();

    buffer.writeln('Halo Kak ${customer.name}!');
    buffer.writeln();
    buffer.writeln('Berikut rincian belanja Jastip Kakak:');
    buffer.writeln();
    buffer.writeln('Trip: ${trip.tripName}');
    buffer.writeln();

    for (int i = 0; i < orders.length; i++) {
      final item = orders[i];
      buffer.writeln('${i + 1}. ${item.itemName}');
      buffer.writeln('   Harga Modal: ${CurrencyFormatter.format(item.basePrice)}');
      buffer.writeln('   Fee: ${CurrencyFormatter.format(item.serviceFee)}');
      if (item.notes != null && item.notes!.trim().isNotEmpty) {
        buffer.writeln('   Catatan: ${item.notes!.trim()}');
      }
      buffer.writeln();
    }

    buffer.writeln('Total Harga Modal: ${CurrencyFormatter.format(subtotalBasePrice)}');
    buffer.writeln('Total Jastip: ${CurrencyFormatter.format(subtotalServiceFee)}');
    buffer.writeln();
    buffer.writeln('TOTAL TAGIHAN: ${CurrencyFormatter.format(totalTagihan)}');
    buffer.writeln();
    buffer.writeln('Berat Akhir: $formattedWeight');
    buffer.writeln();
    buffer.writeln('Terima kasih sudah menggunakan layanan Jastip kami!');

    return buffer.toString();
  }

  @override
  List<Object?> get props => [
        customer,
        trip,
        orders,
        finalWeight,
        packingStatus,
      ];
}
