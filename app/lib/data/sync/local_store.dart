import '../remote/sync_models.dart';
import 'conflict_resolver.dart';

/// Low-level, table-generic access the [SyncService] needs. Kept as a pure
/// abstraction (no `sqflite`/Flutter import) so the sync engine can be unit-tested
/// with an in-memory fake. The SQLite implementation lives in `sqflite_local_store.dart`.
abstract class LocalStore {
  /// Rows whose `sync_status = 'PENDING'`.
  Future<List<Row>> pendingRows(String table);

  /// All rows in the table.
  Future<List<Row>> allRows(String table);

  /// Insert-or-replace the given rows (used to apply cloud updates).
  Future<void> upsertRows(String table, List<Row> rows);

  /// Flip the given rows' `sync_status` to 'SYNCED' (matched by [pkColumns]).
  Future<void> markSynced(String table, List<String> pkColumns, List<Row> rows);
}

/// Builds a `{pkString: row}` index for a list of rows.
Map<String, Row> indexByPk(List<Row> rows, List<String> pkColumns) => {
      for (final row in rows) pkOf(row, pkColumns): row,
    };
