import '../../../core/errors/app_exceptions.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/models/trip_model.dart';

abstract class TripRepository {
  Future<List<TripModel>> getAllTrips();
  Future<List<TripModel>> getActiveTrips();
  Future<TripModel?> getTripById(String id);
  Future<TripModel> createTrip(TripModel trip);
  Future<TripModel> updateTrip(TripModel trip);
  Future<void> updateTripStatus(String tripId, String newStatus);
  Future<void> deleteTrip(String tripId);
}

class SupabaseTripRepository implements TripRepository {
  final SupabaseService _supabaseService;

  // Local in-memory store for fallback/offline dev mode
  static final List<TripModel> _devTrips = [
    TripModel(
      id: 'b0000000-0000-0000-0000-000000000001',
      tripName: 'Trip Jepang November 2026',
      destination: 'Tokyo & Osaka, Jepang',
      startDate: DateTime(2026, 11, 1),
      endDate: DateTime(2026, 11, 7),
      status: 'active',
      createdAt: DateTime.now(),
    ),
    TripModel(
      id: 'b0000000-0000-0000-0000-000000000002',
      tripName: 'Trip Korea Autumn 2026',
      destination: 'Seoul, Korea Selatan',
      startDate: DateTime(2026, 10, 15),
      endDate: DateTime(2026, 10, 22),
      status: 'completed',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
    ),
    TripModel(
      id: 'b0000000-0000-0000-0000-000000000003',
      tripName: 'Trip Bangkok Flash Sale',
      destination: 'Bangkok, Thailand',
      startDate: DateTime(2026, 11, 20),
      endDate: DateTime(2026, 11, 25),
      status: 'packing',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  SupabaseTripRepository({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService.instance;

  @override
  Future<List<TripModel>> getAllTrips() async {
    if (!_supabaseService.isInitialized) {
      return List.unmodifiable(_devTrips);
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('trips')
          .select()
          .order('start_date', ascending: false);

      return (response as List).map((row) => TripModel.fromMap(row)).toList();
    });
  }

  @override
  Future<List<TripModel>> getActiveTrips() async {
    if (!_supabaseService.isInitialized) {
      return _devTrips.where((t) => t.status == 'active').toList();
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('trips')
          .select()
          .eq('status', 'active')
          .order('start_date', ascending: true);

      return (response as List).map((row) => TripModel.fromMap(row)).toList();
    });
  }

  @override
  Future<TripModel?> getTripById(String id) async {
    if (!_supabaseService.isInitialized) {
      final index = _devTrips.indexWhere((t) => t.id == id);
      return index != -1 ? _devTrips[index] : null;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('trips')
          .select()
          .eq('id', id)
          .maybeSingle();

      if (response == null) return null;
      return TripModel.fromMap(response);
    });
  }

  @override
  Future<TripModel> createTrip(TripModel trip) async {
    if (trip.tripName.trim().isEmpty) {
      throw const ValidationException('Nama trip wajib diisi.');
    }
    if (trip.destination.trim().isEmpty) {
      throw const ValidationException('Negara/kota tujuan wajib diisi.');
    }
    if (trip.endDate.isBefore(trip.startDate)) {
      throw const ValidationException('Tanggal selesai tidak boleh sebelum tanggal mulai.');
    }

    if (!_supabaseService.isInitialized) {
      _devTrips.insert(0, trip);
      return trip;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('trips')
          .insert(trip.toMap())
          .select()
          .single();

      return TripModel.fromMap(response);
    });
  }

  @override
  Future<TripModel> updateTrip(TripModel trip) async {
    if (!_supabaseService.isInitialized) {
      final index = _devTrips.indexWhere((t) => t.id == trip.id);
      if (index != -1) {
        _devTrips[index] = trip;
        return trip;
      }
      throw const NotFoundException('Trip tidak ditemukan.');
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('trips')
          .update(trip.toMap())
          .eq('id', trip.id)
          .select()
          .single();

      return TripModel.fromMap(response);
    });
  }

  @override
  Future<void> updateTripStatus(String tripId, String newStatus) async {
    if (!_supabaseService.isInitialized) {
      final index = _devTrips.indexWhere((t) => t.id == tripId);
      if (index != -1) {
        _devTrips[index] = _devTrips[index].copyWith(status: newStatus);
        return;
      }
      throw const NotFoundException('Trip tidak ditemukan.');
    }

    return SupabaseService.safeCall(() async {
      await _supabaseService.client
          .from('trips')
          .update({'status': newStatus})
          .eq('id', tripId);
    });
  }

  @override
  Future<void> deleteTrip(String tripId) async {
    if (!_supabaseService.isInitialized) {
      _devTrips.removeWhere((t) => t.id == tripId);
      return;
    }

    return SupabaseService.safeCall(() async {
      await _supabaseService.client.from('trips').delete().eq('id', tripId);
    });
  }
}
