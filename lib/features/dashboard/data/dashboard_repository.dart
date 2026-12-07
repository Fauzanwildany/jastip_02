import '../../../core/services/supabase_service.dart';
import '../../../shared/models/trip_model.dart';
import '../../trips/data/trip_repository.dart';

class DashboardSummary {
  final int activeTripsCount;
  final int totalOrdersCount;
  final int pendingOrdersCount;
  final int boughtOrdersCount;
  final List<TripModel> activeTrips;
  final List<TripModel> completedTrips;

  DashboardSummary({
    required this.activeTripsCount,
    required this.totalOrdersCount,
    required this.pendingOrdersCount,
    required this.boughtOrdersCount,
    required this.activeTrips,
    required this.completedTrips,
  });
}

abstract class DashboardRepository {
  Future<DashboardSummary> getDashboardSummary();
}

class SupabaseDashboardRepository implements DashboardRepository {
  final SupabaseService _supabaseService;
  final TripRepository _tripRepository;

  SupabaseDashboardRepository({
    SupabaseService? supabaseService,
    TripRepository? tripRepository,
  })  : _supabaseService = supabaseService ?? SupabaseService.instance,
        _tripRepository = tripRepository ?? SupabaseTripRepository();

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    final allTrips = await _tripRepository.getAllTrips();
    final activeTrips = allTrips.where((t) => t.status == 'active').toList();
    final completedTrips = allTrips.where((t) => t.status == 'completed').toList();

    if (!_supabaseService.isInitialized) {
      return DashboardSummary(
        activeTripsCount: activeTrips.length,
        totalOrdersCount: 6,
        pendingOrdersCount: 3,
        boughtOrdersCount: 3,
        activeTrips: activeTrips,
        completedTrips: completedTrips,
      );
    }

    return SupabaseService.safeCall(() async {
      final activeTripIds = activeTrips.map((t) => t.id).toList();

      if (activeTripIds.isEmpty) {
        return DashboardSummary(
          activeTripsCount: 0,
          totalOrdersCount: 0,
          pendingOrdersCount: 0,
          boughtOrdersCount: 0,
          activeTrips: [],
          completedTrips: completedTrips,
        );
      }

      final ordersResponse = await _supabaseService.client
          .from('orders')
          .select('id, status')
          .inFilter('trip_id', activeTripIds);

      final List ordersList = ordersResponse as List;
      final total = ordersList.length;
      final pending = ordersList.where((o) => o['status'] == 'Pending').length;
      final bought = ordersList.where((o) => o['status'] == 'Bought').length;

      return DashboardSummary(
        activeTripsCount: activeTrips.length,
        totalOrdersCount: total,
        pendingOrdersCount: pending,
        boughtOrdersCount: bought,
        activeTrips: activeTrips,
        completedTrips: completedTrips,
      );
    });
  }
}
