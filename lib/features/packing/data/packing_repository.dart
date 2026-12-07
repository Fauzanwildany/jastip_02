import '../../../core/errors/app_exceptions.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/models/billing_summary_model.dart';
import '../../../shared/models/customer_model.dart';
import '../../../shared/models/order_model.dart';
import '../../../shared/models/packing_detail_model.dart';
import '../../../shared/models/trip_model.dart';

abstract class PackingRepository {
  Future<List<CustomerPackingOverview>> getCustomersOverviewInTrip(String tripId);
  Future<PackingDetailModel> getOrCreatePackingDetail(String tripId, String customerId);
  Future<void> updateFinalWeight(String tripId, String customerId, double weight);
  Future<void> toggleOrderItemPacked({
    required String orderId,
    required String packingDetailId,
    required bool isPacked,
  });
  Future<BillingSummaryModel> getBillingSummary(String tripId, String customerId);
}

class CustomerPackingOverview {
  final CustomerModel customer;
  final int totalItems;
  final int packedItems;
  final double totalBasePrice;
  final double totalServiceFee;
  final double finalWeight;
  final String packingStatus;

  CustomerPackingOverview({
    required this.customer,
    required this.totalItems,
    required this.packedItems,
    required this.totalBasePrice,
    required this.totalServiceFee,
    required this.finalWeight,
    required this.packingStatus,
  });

  double get grandTotal => totalBasePrice + totalServiceFee;
  bool get isFullyPacked => totalItems > 0 && packedItems == totalItems;
}

class SupabasePackingRepository implements PackingRepository {
  final SupabaseService _supabaseService;

  SupabasePackingRepository({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService.instance;

  // In-memory fallback tracking for dev mode
  static final Map<String, double> _devWeights = {};
  static final Map<String, bool> _devPackedState = {
    'c0000000-0000-0000-0000-000000000001': true,
  };

  @override
  Future<List<CustomerPackingOverview>> getCustomersOverviewInTrip(String tripId) async {
    if (!_supabaseService.isInitialized) {
      return [
        CustomerPackingOverview(
          customer: const CustomerModel(
            id: 'a0000000-0000-0000-0000-000000000001',
            name: 'Siti Aisyah',
            phoneNumber: '081234567890',
            address: 'Jl. Sudirman No. 45, Jakarta Selatan',
            shippingPreference: 'JNE YES',
          ),
          totalItems: 2,
          packedItems: _devPackedState['c0000000-0000-0000-0000-000000000001'] == true ? 1 : 0,
          totalBasePrice: 2400000.0,
          totalServiceFee: 200000.0,
          finalWeight: _devWeights['a0000000-0000-0000-0000-000000000001'] ?? 2.5,
          packingStatus: 'In Progress',
        ),
        CustomerPackingOverview(
          customer: const CustomerModel(
            id: 'a0000000-0000-0000-0000-000000000002',
            name: 'Budi Santoso',
            phoneNumber: '085712345678',
            address: 'Jl. Riau No. 12, Bandung',
            shippingPreference: 'SiCepat BEST',
          ),
          totalItems: 1,
          packedItems: 0,
          totalBasePrice: 175000.0,
          totalServiceFee: 25000.0,
          finalWeight: 0.0,
          packingStatus: 'Pending',
        ),
        CustomerPackingOverview(
          customer: const CustomerModel(
            id: 'a0000000-0000-0000-0000-000000000003',
            name: 'Zahra Amalia',
            phoneNumber: '087890123456',
            address: 'Pakuwon City Laguna Blok B-4, Surabaya',
            shippingPreference: 'J&T Express',
          ),
          totalItems: 1,
          packedItems: 0,
          totalBasePrice: 320000.0,
          totalServiceFee: 40000.0,
          finalWeight: 0.0,
          packingStatus: 'Pending',
        ),
      ];
    }

    return SupabaseService.safeCall(() async {
      // Fetch orders for this trip with customer data
      final ordersRes = await _supabaseService.client
          .from('orders')
          .select('*, customers(*)')
          .eq('trip_id', tripId);

      // Fetch packing details for this trip
      final packingRes = await _supabaseService.client
          .from('packing_details')
          .select('*, order_packing(*)')
          .eq('trip_id', tripId);

      final Map<String, CustomerModel> customers = {};
      final Map<String, List<OrderModel>> ordersByCustomer = {};

      for (var row in ordersRes) {
        final order = OrderModel.fromMap(row);
        final custData = row['customers'] as Map<String, dynamic>;
        final customer = CustomerModel.fromMap(custData);

        customers[customer.id] = customer;
        ordersByCustomer.putIfAbsent(customer.id, () => []).add(order);
      }

      final List<CustomerPackingOverview> result = [];

      for (var entry in customers.entries) {
        final custId = entry.key;
        final cust = entry.value;
        final cOrders = ordersByCustomer[custId] ?? [];

        final packingRow = (packingRes as List).firstWhere(
          (p) => p['customer_id'] == custId,
          orElse: () => <String, dynamic>{},
        );

        double weight = 0.0;
        String status = 'Pending';
        int packedCount = 0;

        if (packingRow.isNotEmpty) {
          weight = (packingRow['final_weight'] as num?)?.toDouble() ?? 0.0;
          status = packingRow['packing_status']?.toString() ?? 'Pending';

          final opList = packingRow['order_packing'] as List? ?? [];
          packedCount = opList.where((op) => op['is_packed'] == true).length;
        }

        final double basePriceSum = cOrders.fold(0.0, (sum, o) => sum + o.basePrice);
        final double feeSum = cOrders.fold(0.0, (sum, o) => sum + o.serviceFee);

        result.add(
          CustomerPackingOverview(
            customer: cust,
            totalItems: cOrders.length,
            packedItems: packedCount,
            totalBasePrice: basePriceSum,
            totalServiceFee: feeSum,
            finalWeight: weight,
            packingStatus: status,
          ),
        );
      }

      return result;
    });
  }

  @override
  Future<PackingDetailModel> getOrCreatePackingDetail(String tripId, String customerId) async {
    if (!_supabaseService.isInitialized) {
      return PackingDetailModel(
        id: 'd0000000-0000-0000-0000-000000000001',
        tripId: tripId,
        customerId: customerId,
        finalWeight: _devWeights[customerId] ?? 2.5,
        packingStatus: 'In Progress',
      );
    }

    return SupabaseService.safeCall(() async {
      final existing = await _supabaseService.client
          .from('packing_details')
          .select()
          .eq('trip_id', tripId)
          .eq('customer_id', customerId)
          .maybeSingle();

      if (existing != null) {
        return PackingDetailModel.fromMap(existing);
      }

      final inserted = await _supabaseService.client
          .from('packing_details')
          .insert({
            'trip_id': tripId,
            'customer_id': customerId,
            'final_weight': 0.0,
            'packing_status': 'Pending',
          })
          .select()
          .single();

      return PackingDetailModel.fromMap(inserted);
    });
  }

  @override
  Future<void> updateFinalWeight(String tripId, String customerId, double weight) async {
    if (weight < 0) {
      throw const ValidationException('Berat akhir tidak boleh bernilai negatif.');
    }

    if (!_supabaseService.isInitialized) {
      _devWeights[customerId] = weight;
      return;
    }

    return SupabaseService.safeCall(() async {
      await _supabaseService.client
          .from('packing_details')
          .upsert({
            'trip_id': tripId,
            'customer_id': customerId,
            'final_weight': weight,
          }, onConflict: 'trip_id,customer_id');
    });
  }

  @override
  Future<void> toggleOrderItemPacked({
    required String orderId,
    required String packingDetailId,
    required bool isPacked,
  }) async {
    if (!_supabaseService.isInitialized) {
      _devPackedState[orderId] = isPacked;
      return;
    }

    return SupabaseService.safeCall(() async {
      await _supabaseService.client.from('order_packing').upsert({
        'order_id': orderId,
        'packing_detail_id': packingDetailId,
        'is_packed': isPacked,
        'packed_at': isPacked ? DateTime.now().toUtc().toIso8601String() : null,
      }, onConflict: 'order_id,packing_detail_id');

      // Update order status if packed
      if (isPacked) {
        await _supabaseService.client
            .from('orders')
            .update({'status': 'Packed'})
            .eq('id', orderId);
      }
    });
  }

  @override
  Future<BillingSummaryModel> getBillingSummary(String tripId, String customerId) async {
    if (!_supabaseService.isInitialized) {
      const cust = CustomerModel(
        id: 'a0000000-0000-0000-0000-000000000001',
        name: 'Siti Aisyah',
        phoneNumber: '081234567890',
        address: 'Jl. Sudirman No. 45, Jakarta Selatan',
        shippingPreference: 'JNE YES',
      );
      final trip = TripModel(
        id: tripId,
        tripName: 'Trip Jepang November 2026',
        destination: 'Tokyo & Osaka, Jepang',
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 7),
      );
      final orders = [
        OrderModel(
          id: 'c0000000-0000-0000-0000-000000000001',
          tripId: tripId,
          customerId: customerId,
          itemName: 'Tas Coach',
          basePrice: 1500000.0,
          serviceFee: 100000.0,
          riskLevel: 'High Risk',
          liveDate: DateTime(2026, 11, 1),
          status: 'Bought',
          isPacked: _devPackedState['c0000000-0000-0000-0000-000000000001'] ?? true,
        ),
        OrderModel(
          id: 'c0000000-0000-0000-0000-000000000002',
          tripId: tripId,
          customerId: customerId,
          itemName: 'Sepatu New Balance',
          basePrice: 900000.0,
          serviceFee: 100000.0,
          riskLevel: 'Normal',
          liveDate: DateTime(2026, 11, 2),
          status: 'Bought',
          isPacked: _devPackedState['c0000000-0000-0000-0000-000000000002'] ?? false,
        ),
      ];

      return BillingSummaryModel(
        customer: cust,
        trip: trip,
        orders: orders,
        finalWeight: _devWeights[customerId] ?? 2.5,
        packingStatus: 'In Progress',
      );
    }

    return SupabaseService.safeCall(() async {
      final tripRes = await _supabaseService.client
          .from('trips')
          .select()
          .eq('id', tripId)
          .single();
      final trip = TripModel.fromMap(tripRes);

      final custRes = await _supabaseService.client
          .from('customers')
          .select()
          .eq('id', customerId)
          .single();
      final customer = CustomerModel.fromMap(custRes);

      final ordersRes = await _supabaseService.client
          .from('orders')
          .select('*, customers(name, phone_number)')
          .eq('trip_id', tripId)
          .eq('customer_id', customerId)
          .order('live_date', ascending: true);

      final packingRes = await _supabaseService.client
          .from('packing_details')
          .select('*, order_packing(*)')
          .eq('trip_id', tripId)
          .eq('customer_id', customerId)
          .maybeSingle();

      double weight = 0.0;
      String pStatus = 'Pending';
      final Map<String, bool> packedMap = {};

      if (packingRes != null) {
        weight = (packingRes['final_weight'] as num?)?.toDouble() ?? 0.0;
        pStatus = packingRes['packing_status']?.toString() ?? 'Pending';

        final opList = packingRes['order_packing'] as List? ?? [];
        for (var op in opList) {
          packedMap[op['order_id'].toString()] = op['is_packed'] == true;
        }
      }

      final orders = (ordersRes as List).map((row) {
        final order = OrderModel.fromMap(row);
        final isPacked = packedMap[order.id] ?? false;
        return order.copyWith(isPacked: isPacked);
      }).toList();

      return BillingSummaryModel(
        customer: customer,
        trip: trip,
        orders: orders,
        finalWeight: weight,
        packingStatus: pStatus,
      );
    });
  }
}
