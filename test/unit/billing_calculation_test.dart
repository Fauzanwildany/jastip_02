import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/core/utils/currency_formatter.dart';
import 'package:jastip_admin/core/utils/phone_formatter.dart';
import 'package:jastip_admin/core/utils/risk_level_helper.dart';
import 'package:jastip_admin/shared/models/billing_summary_model.dart';
import 'package:jastip_admin/shared/models/customer_model.dart';
import 'package:jastip_admin/shared/models/order_model.dart';
import 'package:jastip_admin/shared/models/trip_model.dart';

void main() {
  group('Order weight serialization', () {
    test('Persists optional item weight and reads it back', () {
      final order = OrderModel(
        id: 'order-1',
        tripId: 'trip-1',
        customerId: 'customer-1',
        itemName: 'Tas',
        basePrice: 500000,
        serviceFee: 0,
        itemWeightKg: 0.75,
        liveDate: DateTime(2026, 11, 1),
      );

      final restored = OrderModel.fromMap(order.toMap());

      expect(order.toMap()['item_weight_kg'], 0.75);
      expect(restored.itemWeightKg, 0.75);
    });
  });

  group('Billing Calculation Tests', () {
    test('Calculates Subtotal Modal, Fee, and Total Tagihan correctly', () {
      const customer = CustomerModel(
        id: 'cust-1',
        name: 'Siti Aisyah',
        phoneNumber: '081234567890',
      );

      final trip = TripModel(
        id: 'trip-1',
        tripName: 'Trip Jepang November 2026',
        destination: 'Tokyo, Jepang',
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 7),
      );

      final orders = [
        OrderModel(
          id: 'ord-1',
          tripId: 'trip-1',
          customerId: 'cust-1',
          itemName: 'Tas Coach',
          basePrice: 1500000.0,
          serviceFee: 100000.0,
          liveDate: DateTime(2026, 11, 1),
          isPacked: true,
        ),
        OrderModel(
          id: 'ord-2',
          tripId: 'trip-1',
          customerId: 'cust-1',
          itemName: 'Sepatu New Balance',
          basePrice: 900000.0,
          serviceFee: 100000.0,
          liveDate: DateTime(2026, 11, 2),
          isPacked: false,
        ),
      ];

      final summary = BillingSummaryModel(
        customer: customer,
        trip: trip,
        orders: orders,
        finalWeight: 2.5,
      );

      // Verify calculations
      expect(summary.subtotalBasePrice, 2400000.0);
      expect(summary.subtotalServiceFee, 200000.0);
      expect(summary.totalTagihan, 2600000.0);
      expect(summary.totalItems, 2);
      expect(summary.packedItemsCount, 1);
      expect(summary.isFullyPacked, false);
      expect(summary.formattedWeight, '2,5 kg');
    });

    test('Generates correct formatted WhatsApp message matching specification',
        () {
      const customer = CustomerModel(
        id: 'cust-1',
        name: 'Siti Aisyah',
        phoneNumber: '081234567890',
      );

      final trip = TripModel(
        id: 'trip-1',
        tripName: 'Trip Jepang November 2026',
        destination: 'Tokyo, Jepang',
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 7),
      );

      final orders = [
        OrderModel(
          id: 'ord-1',
          tripId: 'trip-1',
          customerId: 'cust-1',
          itemName: 'Tas Coach',
          basePrice: 1500000.0,
          serviceFee: 100000.0,
          liveDate: DateTime(2026, 11, 1),
        ),
        OrderModel(
          id: 'ord-2',
          tripId: 'trip-1',
          customerId: 'cust-1',
          itemName: 'Sepatu New Balance',
          basePrice: 900000.0,
          serviceFee: 100000.0,
          liveDate: DateTime(2026, 11, 2),
        ),
      ];

      final summary = BillingSummaryModel(
        customer: customer,
        trip: trip,
        orders: orders,
        finalWeight: 2.5,
      );

      final message = summary.generateWhatsAppMessage();

      expect(message.contains('Halo Kak Siti Aisyah!'), true);
      expect(message.contains('Trip: Trip Jepang November 2026'), true);
      expect(message.contains('1. Tas Coach'), true);
      expect(message.contains('Harga Modal: Rp1.500.000'), true);
      expect(message.contains('Fee: Rp100.000'), true);
      expect(message.contains('2. Sepatu New Balance'), true);
      expect(message.contains('Harga Modal: Rp900.000'), true);
      expect(message.contains('Total Harga Modal: Rp2.400.000'), true);
      expect(message.contains('Total Jastip: Rp200.000'), true);
      expect(message.contains('TOTAL TAGIHAN: Rp2.600.000'), true);
      expect(message.contains('Berat Akhir: 2,5 kg'), true);
      expect(
          message
              .contains('Terima kasih sudah menggunakan layanan Jastip kami!'),
          true);
    });
  });

  group('Phone Number Formatting Tests', () {
    test('Converts local 08xxx to WhatsApp international format 628xxx', () {
      expect(PhoneFormatter.toWhatsAppFormat('081234567890'), '6281234567890');
      expect(
          PhoneFormatter.toWhatsAppFormat('0812-3456-7890'), '6281234567890');
      expect(PhoneFormatter.toWhatsAppFormat('+62 812 3456 7890'),
          '6281234567890');
      expect(PhoneFormatter.toWhatsAppFormat('81234567890'), '6281234567890');
    });

    test('Validates Indonesian mobile numbers', () {
      expect(PhoneFormatter.isValidIndonesianPhone('081234567890'), true);
      expect(PhoneFormatter.isValidIndonesianPhone('6285712345678'), true);
      expect(PhoneFormatter.isValidIndonesianPhone('12345'), false);
      expect(PhoneFormatter.isValidIndonesianPhone(''), false);
    });
  });

  group('Currency Formatter Tests', () {
    test('Formats Rupiah correctly', () {
      expect(CurrencyFormatter.format(1500000), 'Rp1.500.000');
      expect(CurrencyFormatter.format(0), 'Rp0');
      expect(CurrencyFormatter.format(null), 'Rp0');
    });

    test('Parses formatted strings to double numbers', () {
      expect(CurrencyFormatter.parse('1.500.000'), 1500000.0);
      expect(CurrencyFormatter.parse('Rp 200.000'), 200000.0);
      expect(CurrencyFormatter.parse(''), 0.0);
      expect(CurrencyFormatter.parse(null), 0.0);
    });
  });

  group('Risk Level Helper Tests', () {
    test('Contains all required risk levels', () {
      expect(RiskLevelHelper.allLevels, contains('Normal'));
      expect(RiskLevelHelper.allLevels, contains('Fragile'));
      expect(RiskLevelHelper.allLevels, contains('High Risk'));
      expect(RiskLevelHelper.allLevels, contains('Hard to Find'));
    });
  });
}
