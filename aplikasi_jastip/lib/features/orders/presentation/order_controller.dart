import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/services/storage_service.dart';
import '../../../shared/models/order_model.dart';
import '../data/order_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return SupabaseOrderRepository();
});

class OrderFilter {
  final String tripId;
  final DateTime? liveDate;
  final String? status;

  const OrderFilter({
    required this.tripId,
    this.liveDate,
    this.status,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderFilter &&
          runtimeType == other.runtimeType &&
          tripId == other.tripId &&
          liveDate == other.liveDate &&
          status == other.status;

  @override
  int get hashCode => tripId.hashCode ^ liveDate.hashCode ^ status.hashCode;
}

final ordersByTripProvider =
    FutureProvider.family<List<OrderModel>, OrderFilter>((ref, filter) async {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getOrdersByTrip(
    filter.tripId,
    liveDate: filter.liveDate,
    status: filter.status,
  );
});

final shoppingHistoryOrdersProvider =
    FutureProvider.family<List<OrderModel>, String>((ref, tripId) async {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getAllOrdersByTripPaginated(tripId);
});

final orderControllerProvider =
    StateNotifierProvider<OrderController, AsyncValue<void>>((ref) {
  final repo = ref.watch(orderRepositoryProvider);
  return OrderController(repo, ref);
});

class OrderController extends StateNotifier<AsyncValue<void>> {
  final OrderRepository _repository;
  final Ref _ref;
  final StorageService _storageService = StorageService();
  bool _isSaving = false;

  OrderController(this._repository, this._ref)
      : super(const AsyncValue.data(null));

  bool get isSaving => _isSaving;

  Future<OrderModel?> createQuickOrder({
    required String tripId,
    required String customerId,
    required String itemName,
    String? category,
    required double basePrice,
    required double serviceFee,
    double? itemWeightKg,
    required String riskLevel,
    String? notes,
    required DateTime liveDate,
    File? screenshotFile,
  }) async {
    // Prevent duplicate rapid tapping
    if (_isSaving) return null;
    _isSaving = true;
    state = const AsyncValue.loading();

    try {
      String? uploadedUrl;
      if (screenshotFile != null) {
        uploadedUrl = await _storageService.uploadOrderScreenshot(
          file: screenshotFile,
          tripId: tripId,
        );
      }

      final newOrder = OrderModel(
        id: const Uuid().v4(),
        tripId: tripId,
        customerId: customerId,
        itemName: itemName.trim(),
        category: category?.trim().isEmpty == true ? null : category?.trim(),
        basePrice: basePrice,
        serviceFee: serviceFee,
        itemWeightKg: itemWeightKg,
        riskLevel: riskLevel,
        notes: notes?.trim(),
        liveDate: liveDate,
        status: 'Pending',
        screenshotUrl: uploadedUrl,
        createdAt: DateTime.now(),
      );

      final saved = await _repository.createOrder(newOrder);

      // Invalidate current orders lists so UI updates instantly
      _ref.invalidate(ordersByTripProvider);
      _ref.invalidate(shoppingHistoryOrdersProvider);
      state = const AsyncValue.data(null);
      return saved;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    } finally {
      _isSaving = false;
    }
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    try {
      await _repository.updateOrderStatus(orderId, newStatus);
      _ref.invalidate(ordersByTripProvider);
      _ref.invalidate(shoppingHistoryOrdersProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> deleteOrder(String orderId) async {
    try {
      await _repository.deleteOrder(orderId);
      _ref.invalidate(ordersByTripProvider);
      _ref.invalidate(shoppingHistoryOrdersProvider);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}
