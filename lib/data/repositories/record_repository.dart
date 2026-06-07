import 'package:sqflite_common/sqlite_api.dart';

import '../../models/capture.dart';
import '../../models/sync_status.dart';
import '../local/table_spec.dart';

/// Reads/writes the local `biometric_record` table. Exposes the README
/// §UI Access Pattern entry point `getRecordsByCow`.
class RecordRepository {
  final Database db;
  RecordRepository(this.db);

  Future<List<Capture>> getAllRecords() async {
    final rows = await db.query(Tables.record, orderBy: 'timestamp DESC');
    return rows.map(Capture.fromMap).toList();
  }

  /// README §UI Access Pattern — getRecordsByCow(cowId).
  Future<List<Capture>> getRecordsByCow(String cowUuid) async {
    final rows = await db.query(
      Tables.record,
      where: 'cow_uuid = ?',
      whereArgs: [cowUuid],
      orderBy: 'timestamp DESC',
    );
    return rows.map(Capture.fromMap).toList();
  }

  Future<Capture> saveRecord(Capture capture) async {
    final stamped = capture.copyWith(
      syncStatus: SyncStatus.pending,
      clientUpdatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert(
      Tables.record,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return stamped;
  }
}
