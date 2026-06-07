import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'schema.dart';
import 'table_spec.dart';

export 'table_spec.dart';

/// Opens the on-device SQLite database that mirrors the cloud schema
/// (README §Local Database). The schema DDL and table metadata live in the
/// Flutter-free `schema.dart` / `table_spec.dart` so the data layer is testable
/// without the Flutter engine; this class only adds the device `openDatabase`.
class AppDatabase {
  static const int version = schemaVersion;
  static const String fileName = 'precision_livestock.db';

  static const String usersTable = Tables.users;
  static const String farmTable = Tables.farm;
  static const String farmAccessTable = Tables.farmAccess;
  static const String cowTable = Tables.cow;
  static const String recordTable = Tables.record;
  static const List<TableSpec> syncSpecs = Tables.syncSpecs;

  final Database db;
  AppDatabase._(this.db);

  /// Opens (and creates on first run) the database at the platform databases
  /// directory, or at [path] when provided.
  static Future<AppDatabase> open({String? path}) async {
    final dbPath = path ?? p.join(await getDatabasesPath(), fileName);
    final database = await openDatabase(
      dbPath,
      version: version,
      onCreate: createSchema,
    );
    return AppDatabase._(database);
  }

  /// Wipes every table (Settings → "Apagar Todos os Dados").
  Future<void> clearAll() => clearAllTables(db);

  Future<void> close() => db.close();
}
