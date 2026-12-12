import '../../../core/services/supabase_service.dart';
import '../../../shared/models/sheet_export_model.dart';

abstract class SheetExportRepository {
  Future<SheetExportModel?> getExportRecord({
    required String tripId,
    required String googleEmail,
  });

  Future<SheetExportModel> saveSpreadsheetId({
    required String tripId,
    required String googleEmail,
    required String spreadsheetId,
  });

  Future<SheetExportModel> markExportSuccess({
    required String tripId,
    required String googleEmail,
    required String spreadsheetId,
    required String dataHash,
    required DateTime exportedAt,
  });
}

class SupabaseSheetExportRepository implements SheetExportRepository {
  final SupabaseService _supabaseService;

  // Local in-memory fallback when Supabase is not initialized
  static final Map<String, SheetExportModel> _devExports = {};

  SupabaseSheetExportRepository({SupabaseService? supabaseService})
      : _supabaseService = supabaseService ?? SupabaseService.instance;

  String _devKey(String tripId, String googleEmail) =>
      '${tripId}_${googleEmail.toLowerCase()}';

  @override
  Future<SheetExportModel?> getExportRecord({
    required String tripId,
    required String googleEmail,
  }) async {
    final normalizedEmail = googleEmail.trim().toLowerCase();
    if (!_supabaseService.isInitialized) {
      return _devExports[_devKey(tripId, normalizedEmail)];
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('sheet_exports')
          .select()
          .eq('trip_id', tripId)
          .eq('google_email', normalizedEmail)
          .maybeSingle();

      if (response == null) return null;
      return SheetExportModel.fromMap(response);
    });
  }

  @override
  Future<SheetExportModel> saveSpreadsheetId({
    required String tripId,
    required String googleEmail,
    required String spreadsheetId,
  }) async {
    final normalizedEmail = googleEmail.trim().toLowerCase();
    if (!_supabaseService.isInitialized) {
      final key = _devKey(tripId, normalizedEmail);
      final existing = _devExports[key];
      final model = SheetExportModel(
        id: existing?.id ?? 'dev-export-$key',
        tripId: tripId,
        googleEmail: normalizedEmail,
        spreadsheetId: spreadsheetId,
        lastExportedAt: null,
        dataHash: null,
        createdAt: existing?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );
      _devExports[key] = model;
      return model;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('sheet_exports')
          .upsert(
            {
              'trip_id': tripId,
              'google_email': normalizedEmail,
              'spreadsheet_id': spreadsheetId,
              'last_exported_at': null,
              'data_hash': null,
            },
            onConflict: 'trip_id,google_email',
          )
          .select()
          .single();

      return SheetExportModel.fromMap(response);
    });
  }

  @override
  Future<SheetExportModel> markExportSuccess({
    required String tripId,
    required String googleEmail,
    required String spreadsheetId,
    required String dataHash,
    required DateTime exportedAt,
  }) async {
    final normalizedEmail = googleEmail.trim().toLowerCase();
    if (!_supabaseService.isInitialized) {
      final key = _devKey(tripId, normalizedEmail);
      final existing = _devExports[key];
      final model = SheetExportModel(
        id: existing?.id ?? 'dev-export-$key',
        tripId: tripId,
        googleEmail: normalizedEmail,
        spreadsheetId: spreadsheetId,
        lastExportedAt: exportedAt,
        dataHash: dataHash,
        createdAt: existing?.createdAt ?? DateTime.now(),
        updatedAt: DateTime.now(),
      );
      _devExports[key] = model;
      return model;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client
          .from('sheet_exports')
          .upsert(
            {
              'trip_id': tripId,
              'google_email': normalizedEmail,
              'spreadsheet_id': spreadsheetId,
              'last_exported_at': exportedAt.toUtc().toIso8601String(),
              'data_hash': dataHash,
            },
            onConflict: 'trip_id,google_email',
          )
          .select()
          .single();

      return SheetExportModel.fromMap(response);
    });
  }
}
