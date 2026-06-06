import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class LocalDb {
  LocalDb({this.inMemory = false});

  final bool inMemory;
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    if (inMemory) {
      return openDatabase(
        inMemoryDatabasePath,
        version: 1,
        onCreate: _createSchema,
      );
    }

    final databasesPath = await getDatabasesPath();
    final dbPath = path.join(databasesPath, 'precision_livestock.db');
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: _createSchema,
    );
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        uid TEXT PRIMARY KEY,
        name TEXT,
        email TEXT NOT NULL UNIQUE,
        role TEXT NOT NULL DEFAULT 'criador'
      )
    ''');

    await db.execute('''
      CREATE TABLE farm (
        farm_uuid TEXT PRIMARY KEY,
        ownerUid TEXT NOT NULL,
        farm_name TEXT NOT NULL,
        location TEXT,
        access_code TEXT UNIQUE,
        access_code_expires_at TEXT,
        FOREIGN KEY (ownerUid) REFERENCES users(uid)
      )
    ''');

    await db.execute('''
      CREATE TABLE farm_access (
        farm_uuid TEXT NOT NULL,
        tecnico_uid TEXT NOT NULL,
        granted_at TEXT NOT NULL,
        PRIMARY KEY (farm_uuid, tecnico_uid),
        FOREIGN KEY (farm_uuid) REFERENCES farm(farm_uuid),
        FOREIGN KEY (tecnico_uid) REFERENCES users(uid)
      )
    ''');

    await db.execute('''
      CREATE TABLE cow (
        cow_uuid TEXT PRIMARY KEY,
        farm_uuid TEXT NOT NULL,
        breed TEXT,
        date_registered TEXT,
        FOREIGN KEY (farm_uuid) REFERENCES farm(farm_uuid)
      )
    ''');

    await db.execute('''
      CREATE TABLE biometric_record (
        record_uuid TEXT PRIMARY KEY,
        cow_uuid TEXT NOT NULL,
        measure_a1 REAL NOT NULL,
        measure_a2 REAL NOT NULL,
        measure_a3 REAL NOT NULL,
        measure_a4 REAL NOT NULL,
        measure_b1 REAL NOT NULL,
        measure_b2 REAL NOT NULL,
        measure_ANC REAL,
        estimated_weight REAL,
        estimated_volume REAL,
        image_path TEXT,
        image_key TEXT,
        capture_timestamp TEXT NOT NULL,
        sync_status TEXT NOT NULL DEFAULT 'PENDING',
        client_updated_at TEXT,
        FOREIGN KEY (cow_uuid) REFERENCES cow(cow_uuid)
      )
    ''');
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }
}
