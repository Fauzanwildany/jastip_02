import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:gotrue/gotrue.dart' as gotrue;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../errors/app_exceptions.dart';

/// Central Supabase service manager handling client access, auth, and error mapping.
class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  SupabaseClient get client {
    if (!_isInitialized) {
      throw const ServerException(
        'Supabase belum diinisialisasi. Pastikan SUPABASE_URL dan SUPABASE_ANON_KEY telah dikonfigurasi.',
      );
    }
    return Supabase.instance.client;
  }

  /// Initialize Supabase from .env or fallback environment variables.
  Future<void> initialize() async {
    try {
      final supabaseUrl = dotenv.env['SUPABASE_URL'] ??
          const String.fromEnvironment('SUPABASE_URL', defaultValue: '');
      final supabasePublishableKey = dotenv.env['SUPABASE_ANON_KEY'] ??
          const String.fromEnvironment('SUPABASE_ANON_KEY', defaultValue: '');

      if (supabaseUrl.isEmpty ||
          supabasePublishableKey.isEmpty ||
          supabaseUrl.contains('your-project-id')) {
        debugPrint(
          '[SupabaseService] Warning: Menggunakan placeholder URL atau Anon Key. Menjalankan mode offline/mock fallback.',
        );
        _isInitialized = false;
        return;
      }

      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabasePublishableKey,
        authOptions: const FlutterAuthClientOptions(
          authFlowType: AuthFlowType.pkce,
        ),
        realtimeClientOptions: const RealtimeClientOptions(
          eventsPerSecond: 10,
        ),
      );

      _isInitialized = true;
      debugPrint('[SupabaseService] Inisialisasi Supabase berhasil.');
    } catch (e) {
      debugPrint('[SupabaseService] Gagal inisialisasi Supabase: $e');
      _isInitialized = false;
    }
  }

  /// Safely executes Supabase calls and wraps Postgrest / Auth errors into AppException.
  static Future<T> safeCall<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on PostgrestException catch (e) {
      debugPrint('[Supabase Error] ${e.code}: ${e.message}');
      if (e.code == '23505') {
        throw const DuplicateDataException(
            'Data ini sudah terdaftar sebelumnya.');
      }
      throw ServerException(e.message);
    } on gotrue.AuthException catch (e) {
      debugPrint('[Auth Error] ${e.message}');
      throw AppException(e.message, code: 'AUTH_ERROR');
    } catch (e) {
      if (e is AppException) rethrow;
      debugPrint('[Unexpected Error] $e');
      throw ServerException('Terjadi kesalahan tidak terduga: ${e.toString()}');
    }
  }
}
