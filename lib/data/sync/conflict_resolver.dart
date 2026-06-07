import '../remote/sync_models.dart';

/// Conflict resolution for the sync engine (README §Sync Flow step 3):
///
/// - If a row exists locally and remotely, keep the newer one (by `client_updated_at`).
/// - Always keep new rows from either side (union).
///
/// Returns the row that should be written locally, or `null` when the local copy
/// already wins (nothing to write). Ties keep the local copy, so the cloud echoing
/// a row back at the same timestamp never clobbers local-only fields. Pure function —
/// unit-tested in isolation.
Row? mergeRemote(Row? local, Row remote) {
  if (local == null) return remote; // new from cloud → union
  return _updatedAt(remote) > _updatedAt(local) ? remote : null;
}

int _updatedAt(Row row) => (row['client_updated_at'] as num?)?.toInt() ?? 0;

/// Builds the primary-key string for a row given its key column(s).
/// Supports composite keys (e.g. farm_access → farm_uuid + tecnico_uid).
String pkOf(Row row, List<String> columns) =>
    columns.map((c) => '${row[c]}').join('|');
