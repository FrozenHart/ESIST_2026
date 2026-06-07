import 'package:sqflite_common/sqlite_api.dart';

import '../../models/location.dart';
import '../../models/sync_status.dart';
import '../../models/user.dart';
import '../local/table_spec.dart';

/// Reads/writes the local `farm` + `farm_access` tables. Exposes the README
/// §UI Access Pattern entry point `getFarmsForUser`.
class FarmRepository {
  final Database db;
  FarmRepository(this.db);

  int get _now => DateTime.now().millisecondsSinceEpoch;

  /// README §UI Access Pattern — getFarmsForUser(userId).
  /// Criadores see the farms they own; técnicos see farms granted via `farm_access`.
  Future<List<FarmLocation>> getFarmsForUser(AppUser user) async {
    if (user.role == 'criador') {
      final rows = await db.query(
        Tables.farm,
        where: 'ownerUid = ?',
        whereArgs: [user.id],
      );
      return rows.map(FarmLocation.fromMap).toList();
    }
    final rows = await db.rawQuery(
      '''
      SELECT f.* FROM ${Tables.farm} f
      INNER JOIN ${Tables.farmAccess} a ON a.farm_uuid = f.farm_uuid
      WHERE a.tecnico_uid = ?
      ''',
      [user.id],
    );
    return rows.map(FarmLocation.fromMap).toList();
  }

  Future<FarmLocation> saveFarm(FarmLocation farm) async {
    final stamped = farm.copyWith(
      syncStatus: SyncStatus.pending,
      clientUpdatedAt: _now,
    );
    await db.insert(
      Tables.farm,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return stamped;
  }

  Future<void> deleteFarm(String farmUuid) async {
    await db.delete(
      Tables.farm,
      where: 'farm_uuid = ?',
      whereArgs: [farmUuid],
    );
    await db.delete(
      Tables.farmAccess,
      where: 'farm_uuid = ?',
      whereArgs: [farmUuid],
    );
  }

  Future<FarmLocation?> findByAccessCode(String code) async {
    final rows = await db.query(
      Tables.farm,
      where: 'access_code = ?',
      whereArgs: [code],
      limit: 1,
    );
    return rows.isEmpty ? null : FarmLocation.fromMap(rows.first);
  }

  /// Grants a técnico access to a farm (idempotent).
  Future<void> grantAccess(String farmUuid, String tecnicoUid) async {
    await db.insert(
      Tables.farmAccess,
      {
        'farm_uuid': farmUuid,
        'tecnico_uid': tecnicoUid,
        'granted_at': _now,
        'sync_status': 'PENDING',
        'client_updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
