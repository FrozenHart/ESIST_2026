// Table names and per-table sync metadata, kept free of any `sqflite` (and thus
// Flutter) dependency so the sync engine and its unit tests can use them without
// pulling in native database code.

/// Metadata for a synchronised table, shared by the repositories and the
/// sync engine. `primaryKey` may be composite (e.g. farm_access).
class TableSpec {
  final String table;
  final String dataset; // name used on GET /sync/pull
  final List<String> primaryKey;
  const TableSpec({
    required this.table,
    required this.dataset,
    required this.primaryKey,
  });
}

/// The local tables that mirror the cloud schema (README §Local Database).
class Tables {
  Tables._();

  static const String users = 'users';
  static const String farm = 'farm';
  static const String farmAccess = 'farm_access';
  static const String cow = 'cow';
  static const String record = 'biometric_record';

  /// Sync order: parents before children so cloud unions apply cleanly.
  static const List<TableSpec> syncSpecs = [
    TableSpec(table: users, dataset: 'users', primaryKey: ['uid']),
    TableSpec(table: farm, dataset: 'farms', primaryKey: ['farm_uuid']),
    TableSpec(
      table: farmAccess,
      dataset: 'farm_access',
      primaryKey: ['farm_uuid', 'tecnico_uid'],
    ),
    TableSpec(table: cow, dataset: 'cows', primaryKey: ['cow_uuid']),
    TableSpec(table: record, dataset: 'records', primaryKey: ['record_uuid']),
  ];
}
