import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../services/storage_service.dart';
import 'local/app_database.dart';

/// One-time migration of data saved by the pre-SQLite app (which stored
/// everything as JSON in `shared_preferences`) into the new local SQLite tables.
/// Rows are inserted as PENDING so the first sync pushes them to the cloud.
/// Guarded by [StorageService.isMigrated] so it runs at most once.
Future<void> migrateLegacyPrefs(Database db, StorageService storage) async {
  if (storage.isMigrated) return;
  final prefs = storage.prefs;
  final now = DateTime.now().millisecondsSinceEpoch;

  Future<void> insert(String table, Map<String, Object?> row) =>
      db.insert(table, row, conflictAlgorithm: ConflictAlgorithm.ignore);

  List<dynamic> list(String key) {
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      return jsonDecode(raw) as List<dynamic>;
    } catch (_) {
      return const [];
    }
  }

  try {
    for (final e in list('precision_livestock_users')) {
      final m = e as Map<String, dynamic>;
      await insert(AppDatabase.usersTable, {
        'uid': m['id'],
        'name': m['name'],
        'email': m['email'],
        'role': m['role'] ?? 'criador',
        'password': m['password'],
        'sync_status': 'PENDING',
        'client_updated_at': now,
      });
    }

    for (final e in list('precision_livestock_locations')) {
      final m = e as Map<String, dynamic>;
      await insert(AppDatabase.farmTable, {
        'farm_uuid': m['id'],
        'ownerUid': m['criadorId'],
        'farm_name': m['name'],
        'location': null,
        'access_code': m['accessCode'],
        'access_code_expires_at': null,
        'sync_status': 'PENDING',
        'client_updated_at': now,
      });
    }

    for (final e in list('precision_livestock_access')) {
      final m = e as Map<String, dynamic>;
      await insert(AppDatabase.farmAccessTable, {
        'farm_uuid': m['locationId'],
        'tecnico_uid': m['tecnicoId'],
        'granted_at': now,
        'sync_status': 'PENDING',
        'client_updated_at': now,
      });
    }

    for (final e in list('precision_livestock_animals')) {
      final m = e as Map<String, dynamic>;
      await insert(AppDatabase.cowTable, {
        'cow_uuid': m['id'],
        'farm_uuid': null,
        'breed': m['breed'],
        'date_registered': m['createdAt'],
        'purpose': m['purpose'],
        'gender': m['gender'],
        'location': m['location'],
        'sync_status': 'PENDING',
        'client_updated_at': (m['createdAt'] as num?)?.toInt() ?? now,
      });
    }

    for (final e in list('precision_livestock_captures')) {
      final m = e as Map<String, dynamic>;
      final measures = jsonEncode({'landmarks': m['landmarks'] ?? const []});
      await insert(AppDatabase.recordTable, {
        'record_uuid': m['id'],
        'cow_uuid': m['animalId'],
        'measures': measures,
        'image_path': m['imageData'],
        'image_key': null,
        'timestamp': m['timestamp'],
        'sync_status': 'PENDING',
        'client_updated_at': (m['timestamp'] as num?)?.toInt() ?? now,
      });
    }
  } finally {
    // Mark as done even if some legacy rows were malformed, so we don't retry forever.
    await storage.setMigrated();
  }
}
