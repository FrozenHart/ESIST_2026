import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../data/sync/sync_service.dart';

/// App preferences and the sync checkpoint. Domain data (users, farms, cows,
/// records) now lives in SQLite via the repositories — this layer only holds the
/// lightweight key/value state: theme, the logged-in session, `lastSyncAt`
/// (README §Sync Flow), and the one-time migration flag.
class StorageService implements SyncCheckpoint {
  static const String _themeKey = 'precision_livestock_theme';
  static const String _authKey = 'precision_livestock_current_user';
  static const String _lastSyncKey = 'precision_livestock_last_sync_at';
  static const String _migratedKey = 'precision_livestock_migrated_v1';

  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  /// Exposed for the legacy-data migration (`lib/data/migration.dart`).
  SharedPreferences get prefs => _prefs;

  // ── Theme ──
  String getTheme() => _prefs.getString(_themeKey) ?? 'dark';
  Future<void> setTheme(String theme) => _prefs.setString(_themeKey, theme);

  // ── Session ──
  AppUser? getCurrentUser() {
    final data = _prefs.getString(_authKey);
    if (data == null) return null;
    final map = Map<String, Object?>.from(jsonDecode(data) as Map);
    // Tolerate a session saved by the pre-SQLite app ({id,...} instead of {uid,...}).
    if (!map.containsKey('uid') && map.containsKey('id')) {
      return AppUser(
        id: map['id'] as String,
        email: (map['email'] as String?) ?? '',
        password: map['password'] as String?,
        role: (map['role'] as String?) ?? 'criador',
      );
    }
    return AppUser.fromMap(map);
  }

  Future<void> setCurrentUser(AppUser? user) async {
    if (user != null) {
      await _prefs.setString(_authKey, jsonEncode(user.toMap()));
    } else {
      await _prefs.remove(_authKey);
    }
  }

  // ── Sync checkpoint (README §Sync Flow — "Track lastSyncAt locally") ──
  @override
  int get lastSyncAt => _prefs.getInt(_lastSyncKey) ?? 0;

  @override
  Future<void> setLastSyncAt(int value) => _prefs.setInt(_lastSyncKey, value);

  // ── Migration flag ──
  bool get isMigrated => _prefs.getBool(_migratedKey) ?? false;
  Future<void> setMigrated() => _prefs.setBool(_migratedKey, true);
}
