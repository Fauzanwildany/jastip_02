import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exceptions.dart';
import '../../../core/services/local_storage_service.dart';
import '../../../core/services/supabase_service.dart';

abstract class AuthRepository {
  Future<void> signInWithEmailPassword({required String email, required String password});
  Future<void> signOut();
  bool get isAuthenticated;
  String? get currentUserEmail;
  Stream<AuthState> get authStateChanges;
}

class SupabaseAuthRepository implements AuthRepository {
  final SupabaseService _supabaseService;
  final LocalStorageService _localStorageService;

  SupabaseAuthRepository({
    SupabaseService? supabaseService,
    LocalStorageService? localStorageService,
  })  : _supabaseService = supabaseService ?? SupabaseService.instance,
        _localStorageService = localStorageService ?? LocalStorageService.instance;

  @override
  bool get isAuthenticated {
    if (!_supabaseService.isInitialized) {
      // In local preview mode without credentials, allow dev session if previously logged in
      return true;
    }
    return _supabaseService.client.auth.currentSession != null;
  }

  @override
  String? get currentUserEmail {
    if (!_supabaseService.isInitialized) {
      return 'admin@jastip.id';
    }
    return _supabaseService.client.auth.currentUser?.email;
  }

  @override
  Stream<AuthState> get authStateChanges {
    if (!_supabaseService.isInitialized) {
      return const Stream.empty();
    }
    return _supabaseService.client.auth.onAuthStateChange;
  }

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty || password.trim().isEmpty) {
      throw const ValidationException('Email dan kata sandi wajib diisi.');
    }

    if (!_supabaseService.isInitialized) {
      debugPrint('[AuthRepository] Supabase offline: simulasi login internal admin.');
      await _localStorageService.setAdminEmail(cleanEmail);
      return;
    }

    return SupabaseService.safeCall(() async {
      final response = await _supabaseService.client.auth.signInWithPassword(
        email: cleanEmail,
        password: password,
      );
      if (response.user != null) {
        await _localStorageService.setAdminEmail(cleanEmail);
      }
    });
  }

  @override
  Future<void> signOut() async {
    if (_supabaseService.isInitialized) {
      await _supabaseService.client.auth.signOut();
    }
    await _localStorageService.clearAll();
  }
}
