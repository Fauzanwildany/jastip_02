import 'package:shared_preferences/shared_preferences.dart';

/// Local storage service using SharedPreferences for fast offline settings and active state persistence.
class LocalStorageService {
  LocalStorageService._();

  static final LocalStorageService instance = LocalStorageService._();

  static const String _keySelectedTripId = 'selected_trip_id';
  static const String _keyAdminEmail = 'admin_email';

  SharedPreferences? _prefs;

  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> setSelectedTripId(String tripId) async {
    await init();
    await _prefs?.setString(_keySelectedTripId, tripId);
  }

  Future<String?> getSelectedTripId() async {
    await init();
    return _prefs?.getString(_keySelectedTripId);
  }

  Future<void> setAdminEmail(String email) async {
    await init();
    await _prefs?.setString(_keyAdminEmail, email);
  }

  Future<String?> getAdminEmail() async {
    await init();
    return _prefs?.getString(_keyAdminEmail);
  }

  Future<void> clearAll() async {
    await init();
    await _prefs?.clear();
  }
}
