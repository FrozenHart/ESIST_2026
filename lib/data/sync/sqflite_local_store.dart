import 'package:sqflite/sqflite.dart';
import '../remote/sync_models.dart';
import 'local_store.dart';

/// SQLite-backed [LocalStore] over the app's [Database].
class SqfliteLocalStore implements LocalStore {
  final Database db;
  final Map<String, Set<String>> _columns = {};

  SqfliteLocalStore(this.db);

  /// Cached column names for a table (used to drop cloud-only fields like
  /// `download_url` before writing).
  Future<Set<String>> _columnsOf(String table) async {
    final cached = _columns[table];
    if (cached != null) return cached;
    final info = await db.rawQuery('PRAGMA table_info($table)');
    final cols = info.map((r) => r['name'] as String).toSet();
    _columns[table] = cols;
    return cols;
  }

  @override
  Future<List<Row>> pendingRows(String table) =>
      db.query(table, where: "sync_status = 'PENDING'");

  @override
  Future<List<Row>> allRows(String table) => db.query(table);

  @override
  Future<void> upsertRows(String table, List<Row> rows) async {
    if (rows.isEmpty) return;
    final cols = await _columnsOf(table);
    final batch = db.batch();
    for (final row in rows) {
      final sanitized = <String, Object?>{
        for (final entry in row.entries)
          if (cols.contains(entry.key)) entry.key: entry.value,
      };
      batch.insert(table, sanitized, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<void> markSynced(
    String table,
    List<String> pkColumns,
    List<Row> rows,
  ) async {
    if (rows.isEmpty) return;
    final where = pkColumns.map((c) => '$c = ?').join(' AND ');
    final batch = db.batch();
    for (final row in rows) {
      batch.update(
        table,
        {'sync_status': 'SYNCED'},
        where: where,
        whereArgs: pkColumns.map((c) => row[c]).toList(),
      );
    }
    await batch.commit(noResult: true);
  }
}
