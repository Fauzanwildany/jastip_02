import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/models/billing_summary_model.dart';
import '../../../shared/models/packing_detail_model.dart';
import '../data/packing_repository.dart';

final packingRepositoryProvider = Provider<PackingRepository>((ref) {
  return SupabasePackingRepository();
});

final customerPackingOverviewProvider = FutureProvider.family<List<CustomerPackingOverview>, String>((ref, tripId) async {
  final repo = ref.watch(packingRepositoryProvider);
  return repo.getCustomersOverviewInTrip(tripId);
});

class CustomerTripKey {
  final String tripId;
  final String customerId;

  const CustomerTripKey({required this.tripId, required this.customerId});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CustomerTripKey &&
          runtimeType == other.runtimeType &&
          tripId == other.tripId &&
          customerId == other.customerId;

  @override
  int get hashCode => tripId.hashCode ^ customerId.hashCode;
}

final billingSummaryProvider = FutureProvider.family<BillingSummaryModel, CustomerTripKey>((ref, key) async {
  final repo = ref.watch(packingRepositoryProvider);
  return repo.getBillingSummary(key.tripId, key.customerId);
});

final packingDetailProvider = FutureProvider.family<PackingDetailModel, CustomerTripKey>((ref, key) async {
  final repo = ref.watch(packingRepositoryProvider);
  return repo.getOrCreatePackingDetail(key.tripId, key.customerId);
});

final packingControllerProvider = StateNotifierProvider<PackingController, AsyncValue<void>>((ref) {
  final repo = ref.watch(packingRepositoryProvider);
  return PackingController(repo, ref);
});

class PackingController extends StateNotifier<AsyncValue<void>> {
  final PackingRepository _repository;
  final Ref _ref;

  PackingController(this._repository, this._ref) : super(const AsyncValue.data(null));

  Future<void> toggleItemPacking({
    required String tripId,
    required String customerId,
    required String orderId,
    required String packingDetailId,
    required bool isPacked,
  }) async {
    try {
      await _repository.toggleOrderItemPacked(
        orderId: orderId,
        packingDetailId: packingDetailId,
        isPacked: isPacked,
      );

      final key = CustomerTripKey(tripId: tripId, customerId: customerId);
      _ref.invalidate(billingSummaryProvider(key));
      _ref.invalidate(customerPackingOverviewProvider(tripId));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateFinalWeight({
    required String tripId,
    required String customerId,
    required double weight,
  }) async {
    state = const AsyncValue.loading();
    try {
      await _repository.updateFinalWeight(tripId, customerId, weight);
      final key = CustomerTripKey(tripId: tripId, customerId: customerId);
      _ref.invalidate(billingSummaryProvider(key));
      _ref.invalidate(customerPackingOverviewProvider(tripId));
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }
}
