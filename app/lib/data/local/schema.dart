import 'package:sqflite_common/sqlite_api.dart';
import 'table_spec.dart';

/// Schema version of the local database.
const int schemaVersion = 1;

/// Builds the full schema that mirrors the cloud (README §Local Database). Every
/// table carries the sync columns `sync_status` ('PENDING' | 'SYNCED') and
/// `client_updated_at`. Lives in a Flutter-free file (only `sqflite_common`
/// interfaces) so it can be created against an in-memory DB in tests.
Future<void> createSchema(Database db, int version) async {
  await db.execute('''
    CREATE TABLE ${Tables.users} (
      uid TEXT PRIMARY KEY,
      name TEXT,
      email TEXT,
      role TEXT,
      password TEXT,
      sync_status TEXT NOT NULL DEFAULT 'PENDING',
      client_updated_at INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE ${Tables.farm} (
      farm_uuid TEXT PRIMARY KEY,
      ownerUid TEXT,
      farm_name TEXT,
      location TEXT,
      access_code TEXT,
      access_code_expires_at INTEGER,
      sync_status TEXT NOT NULL DEFAULT 'PENDING',
      client_updated_at INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE ${Tables.farmAccess} (
      farm_uuid TEXT NOT NULL,
      tecnico_uid TEXT NOT NULL,
      granted_at INTEGER,
      sync_status TEXT NOT NULL DEFAULT 'PENDING',
      client_updated_at INTEGER NOT NULL DEFAULT 0,
      PRIMARY KEY (farm_uuid, tecnico_uid)
    )
  ''');
  await db.execute('''
    CREATE TABLE ${Tables.cow} (
      cow_uuid TEXT PRIMARY KEY,
      farm_uuid TEXT,
      breed TEXT,
      date_registered INTEGER,
      purpose TEXT,
      gender TEXT,
      location TEXT,
      sync_status TEXT NOT NULL DEFAULT 'PENDING',
      client_updated_at INTEGER NOT NULL DEFAULT 0
    )
  ''');
  await db.execute('''
    CREATE TABLE ${Tables.record} (
      record_uuid TEXT PRIMARY KEY,
      cow_uuid TEXT,
      measures TEXT,
      image_path TEXT,
      image_key TEXT,
      timestamp INTEGER,
      sync_status TEXT NOT NULL DEFAULT 'PENDING',
      client_updated_at INTEGER NOT NULL DEFAULT 0
    )
  ''');
}

/// Deletes every row from all synced tables (Settings → "Apagar Todos os Dados").
Future<void> clearAllTables(Database db) async {
  final batch = db.batch();
  for (final spec in Tables.syncSpecs) {
    batch.delete(spec.table);
  }
  await batch.commit(noResult: true);
}
