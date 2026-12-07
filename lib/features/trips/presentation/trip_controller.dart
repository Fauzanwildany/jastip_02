import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../shared/models/trip_model.dart';
import '../data/trip_repository.dart';

final tripRepositoryProvider = Provider<TripRepository>((ref) {
  return SupabaseTripRepository();
});

final allTripsProvider = FutureProvider<List<TripModel>>((ref) async {
  final repo = ref.watch(tripRepositoryProvider);
  return repo.getAllTrips();
});

final activeTripsProvider = FutureProvider<List<TripModel>>((ref) async {
  final repo = ref.watch(tripRepositoryProvider);
  return repo.getActiveTrips();
});

/// Currently selected active trip for the session.
final selectedTripProvider = StateNotifierProvider<SelectedTripNotifier, AsyncValue<TripModel?>>((ref) {
  final repo = ref.watch(tripRepositoryProvider);
  return SelectedTripNotifier(repo);
});

class SelectedTripNotifier extends StateNotifier<AsyncValue<TripModel?>> {
  final TripRepository _repository;

  SelectedTripNotifier(this._repository) : super(const AsyncValue.loading()) {
    _loadInitialSelectedTrip();
  }

  Future<void> _loadInitialSelectedTrip() async {
    try {
      final savedId = await LocalStorageService.instance.getSelectedTripId();
      if (savedId != null) {
        final trip = await _repository.getTripById(savedId);
        if (trip != null) {
          state = AsyncValue.data(trip);
          return;
        }
      }
      final active = await _repository.getActiveTrips();
      if (active.isNotEmpty) {
        await LocalStorageService.instance.setSelectedTripId(active.first.id);
        state = AsyncValue.data(active.first);
      } else {
        state = const AsyncValue.data(null);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> selectTrip(TripModel trip) async {
    await LocalStorageService.instance.setSelectedTripId(trip.id);
    state = AsyncValue.data(trip);
  }

  Future<void> refresh() async {
    await _loadInitialSelectedTrip();
  }
}
