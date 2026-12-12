import '../../../core/errors/app_exceptions.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/models/order_model.dart';

abstract class OrderRepository {
  Future<OrderModel> createOrder(OrderModel order);
  Future<List<OrderModel>> getOrdersByTrip(String tripId,
      {DateTime? liveDate, String? status});
  Future<List<OrderModel>> getAllOrdersByTripPaginated(String tripId,
      {int pageSize = 500});
  Future<List<OrderModel>> getOrdersByCustomerAndTrip(
      String customerId, String tripId);
  Future<OrderModel> updateOrder(OrderModel order);
  Future<void> updateOrderStatus(String orderId, String status);
  Future<void> deleteOrder(String orderId);
  Stream<List<OrderModel>> watchOrders(String tripId);
}

class SupabaseOrderRepository implements OrderRepository {
  final SupabaseService _supabaseService;

  static final List<OrderModel> _devOrders = [
    OrderModel(
      id: 'c0000000-0000-0000-0000-000000000001',
      tripId: 'b0000000-0000-0000-0000-000000000001',
      customerId: 'a0000000-0000-0000-0000-000000000001',
      customerName: 'Siti Aisyah',
      customerPhone: '081234567890',
      itemName: 'Tas Coach Signature Canvas',
      screenshotUrl:
          'https://images.unsplash.com/photo-1584917865442-de89df76afd3?w=500',
      basePrice: 1500000.0,
      serviceFee: 100000.0,
      riskLevel: 'High Risk',
      notes: 'Warna Khaki Brown, minta struk asli & paper bag',
      liveDate: DateTime(2026, 11, 1),
      status: 'Bought',
      isPacked: true,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    OrderModel(
      id: 'c0000000-0000-0000-0000-000000000002',
      tripId: 'b0000000-0000-0000-0000-000000000001',
      customerId: 'a0000000-0000-0000-0000-000000000001',
      customerName: 'Siti Aisyah',
      customerPhone: '081234567890',
      itemName: 'Sepatu New Balance 574 Grey (Size 38)',
      screenshotUrl:
          'https://images.unsplash.com/photo-1539185441755-769473a23570?w=500',
      basePrice: 900000.0,
      serviceFee: 100000.0,
      riskLevel: 'Normal',
      notes: 'Kotak sepatu jangan dipenyet, minta bubble wrap',
      liveDate: DateTime(2026, 11, 2),
      status: 'Bought',
      isPacked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
    OrderModel(
      id: 'c0000000-0000-0000-0000-000000000003',
      tripId: 'b0000000-0000-0000-0000-000000000001',
      customerId: 'a0000000-0000-0000-0000-000000000002',
      customerName: 'Budi Santoso',
      customerPhone: '085712345678',
      itemName: 'Tokyo Banana KitKat Box of 16',
      screenshotUrl:
          'https://images.unsplash.com/photo-1541781774459-bb2af2f05b55?w=500',
      basePrice: 175000.0,
      serviceFee: 25000.0,
      riskLevel: 'Fragile',
      notes: 'Beli di bandara Haneda atau Tokyo Station, exp minimal 3 bulan',
      liveDate: DateTime(2026, 11, 1),
      status: 'Pending',
      isPacked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
    OrderModel(
      id: 'c0000000-0000-0000-0000-000000000004',
      tripId: 'b0000000-0000-0000-0000-000000000001',
      customerId: 'a0000000-0000-0000-0000-000000000003',
      customerName: 'Zahra Amalia',
      customerPhone: '087890123456',
      itemName: 'Shiseido Anessa Sunscreen Gold 60ml',
      screenshotUrl:
          'https://images.unsplash.com/photo-1522337360788-8b13dee7a37e?w=500',
      basePrice: 320000.0,
      serviceFee: 40000.0,
      riskLevel: 'Normal',
      notes: 'Kemasan terbaru 2026, beli di Matsumoto Kiyoshi',
      liveDate: DateTime(2026, 11, 1),
      status: 'Bought',
      isPacked: false,
      createdAt: DateTime.now().subtract(const Duration(days: 3)),
    ),
  ];

  SupabaseOrderRepository({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService.instance;

  @override
  Future<OrderModel> createOrder(OrderModel order) async {
    if (order.itemName.trim().isEmpty) {
      throw const ValidationException('Nama barang wajib diisi.');
    }
    if (order.basePrice < 0) {
      throw const ValidationException('Harga modal tidak boleh negatif.');
    }
    if (order.serviceFee < 0) {
      throw const ValidationException(
          'Jastip / service fee tidak boleh negatif.');
    }
    if (order.itemWeightKg != null && order.itemWeightKg! < 0) {
      throw const ValidationException('Berat barang tidak boleh negatif.');
    }
    if (order.customerId.isEmpty) {
      throw const ValidationException('Pelanggan wajib dipilih.');
    }
    if (order.tripId.isEmpty) {
      throw const ValidationException('Trip wajib dipilih.');
    }

    if (!_supabaseService.isInitialized) {
      _devOrders.insert(0, order);
      return order;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('orders')
          .insert(order.toMap())
          .select('*, customers(name, phone_number)')
          .single();

      return OrderModel.fromMap(response);
    });
  }

  @override
  Future<List<OrderModel>> getOrdersByTrip(
    String tripId, {
    DateTime? liveDate,
    String? status,
  }) async {
    if (!_supabaseService.isInitialized) {
      var result = _devOrders.where((o) => o.tripId == tripId).toList();
      if (liveDate != null) {
        result = result
            .where((o) =>
                o.liveDate.year == liveDate.year &&
                o.liveDate.month == liveDate.month &&
                o.liveDate.day == liveDate.day)
            .toList();
      }
      if (status != null && status != 'Semua') {
        result = result.where((o) => o.status == status).toList();
      }
      return result;
    }

    return SupabaseService.safeCall(() async {
      var query = _supabaseService.client
          .from('orders')
          .select('*, customers(name, phone_number)')
          .eq('trip_id', tripId);

      if (liveDate != null) {
        final dateStr =
            "${liveDate.year.toString().padLeft(4, '0')}-${liveDate.month.toString().padLeft(2, '0')}-${liveDate.day.toString().padLeft(2, '0')}";
        query = query.eq('live_date', dateStr);
      }

      if (status != null && status != 'Semua') {
        query = query.eq('status', status);
      }

      final response = await query.order('created_at', ascending: false);
      return (response as List).map((row) => OrderModel.fromMap(row)).toList();
    });
  }

  @override
  Future<List<OrderModel>> getAllOrdersByTripPaginated(
    String tripId, {
    int pageSize = 500,
  }) async {
    if (!_supabaseService.isInitialized) {
      final result = _devOrders.where((o) => o.tripId == tripId).toList()
        ..sort((a, b) {
          final dateCmp = a.liveDate.compareTo(b.liveDate);
          if (dateCmp != 0) return dateCmp;
          final createdCmp = (a.createdAt ?? DateTime(1970))
              .compareTo(b.createdAt ?? DateTime(1970));
          if (createdCmp != 0) return createdCmp;
          return a.id.compareTo(b.id);
        });
      return result;
    }

    return SupabaseService.safeCall(() async {
      final allOrders = <OrderModel>[];
      var from = 0;

      while (true) {
        final to = from + pageSize - 1;
        final response = await _supabaseService.client
            .from('orders')
            .select('*, customers(name, phone_number)')
            .eq('trip_id', tripId)
            .order('live_date', ascending: true)
            .order('created_at', ascending: true)
            .order('id', ascending: true)
            .range(from, to);

        final batch =
            (response as List).map((row) => OrderModel.fromMap(row)).toList();
        allOrders.addAll(batch);

        if (batch.length < pageSize) {
          break;
        }
        from += pageSize;
      }

      return allOrders;
    });
  }

  @override
  Future<List<OrderModel>> getOrdersByCustomerAndTrip(
    String customerId,
    String tripId,
  ) async {
    if (!_supabaseService.isInitialized) {
      return _devOrders
          .where((o) => o.customerId == customerId && o.tripId == tripId)
          .toList();
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('orders')
          .select('*, customers(name, phone_number)')
          .eq('customer_id', customerId)
          .eq('trip_id', tripId)
          .order('live_date', ascending: true);

      return (response as List).map((row) => OrderModel.fromMap(row)).toList();
    });
  }

  @override
  Future<OrderModel> updateOrder(OrderModel order) async {
    if (!_supabaseService.isInitialized) {
      final index = _devOrders.indexWhere((o) => o.id == order.id);
      if (index != -1) {
        _devOrders[index] = order;
        return order;
      }
      throw const NotFoundException('Pesanan tidak ditemukan.');
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('orders')
          .update(order.toMap())
          .eq('id', order.id)
          .select('*, customers(name, phone_number)')
          .single();

      return OrderModel.fromMap(response);
    });
  }

  @override
  Future<void> updateOrderStatus(String orderId, String status) async {
    if (!_supabaseService.isInitialized) {
      final index = _devOrders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        _devOrders[index] = _devOrders[index].copyWith(status: status);
        return;
      }
      throw const NotFoundException('Pesanan tidak ditemukan.');
    }

    return SupabaseService.safeCall(() async {
      await _supabaseService.client
          .from('orders')
          .update({'status': status}).eq('id', orderId);
    });
  }

  @override
  Future<void> deleteOrder(String orderId) async {
    if (!_supabaseService.isInitialized) {
      _devOrders.removeWhere((o) => o.id == orderId);
      return;
    }

    return SupabaseService.safeCall(() async {
      await _supabaseService.client.from('orders').delete().eq('id', orderId);
    });
  }

  @override
  Stream<List<OrderModel>> watchOrders(String tripId) {
    if (!_supabaseService.isInitialized) {
      return Stream.value(_devOrders.where((o) => o.tripId == tripId).toList());
    }

    return _supabaseService.client
        .from('orders')
        .stream(primaryKey: ['id'])
        .eq('trip_id', tripId)
        .map((rows) => rows.map((r) => OrderModel.fromMap(r)).toList());
  }
}
