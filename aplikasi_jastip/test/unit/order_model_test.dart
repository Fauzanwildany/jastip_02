import 'package:flutter_test/flutter_test.dart';
import 'package:jastip_admin/shared/models/order_model.dart';

void main() {
  test('category is preserved when an order is serialized and restored', () {
    final order = OrderModel(
      id: 'order-1',
      tripId: 'trip-1',
      customerId: 'customer-1',
      itemName: 'Tas kulit',
      category: 'Tas',
      basePrice: 100000,
      serviceFee: 0,
      liveDate: DateTime(2026, 12, 16),
    );

    final restored = OrderModel.fromMap(order.toMap());

    expect(order.toMap()['category'], 'Tas');
    expect(restored.category, 'Tas');
  });
}
