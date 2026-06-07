/// Per-row sync state, mirrored in the `sync_status` column of every local table
/// (README §Local Database — "Additional sync fields").
enum SyncStatus {
  pending,
  synced;

  /// Value stored in SQLite / sent to the cloud ('PENDING' or 'SYNCED').
  String get dbValue => this == SyncStatus.synced ? 'SYNCED' : 'PENDING';

  /// Parses the stored value; anything that isn't 'SYNCED' is treated as pending.
  static SyncStatus fromDb(Object? value) =>
      value == 'SYNCED' ? SyncStatus.synced : SyncStatus.pending;
}
