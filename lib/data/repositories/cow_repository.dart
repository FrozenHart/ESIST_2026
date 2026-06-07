import 'package:sqflite_common/sqlite_api.dart';

import '../../models/animal.dart';
import '../../models/sync_status.dart';
import '../local/table_spec.dart';

/// Reads/writes the local `cow` table. Exposes the README §UI Access Pattern
/// entry point `getCowsByFarm`.
class CowRepository {
  final Database db;
  CowRepository(this.db);

  Future<List<Animal>> getAllCows() async {
    final rows = await db.query(Tables.cow);
    return rows.map(Animal.fromMap).toList();
  }

  /// README §UI Access Pattern — getCowsByFarm(farmId).
  Future<List<Animal>> getCowsByFarm(String farmUuid) async {
    final rows = await db.query(
      Tables.cow,
      where: 'farm_uuid = ?',
      whereArgs: [farmUuid],
    );
    return rows.map(Animal.fromMap).toList();
  }

  Future<Animal?> getCowById(String cowUuid) async {
    final rows = await db.query(
      Tables.cow,
      where: 'cow_uuid = ?',
      whereArgs: [cowUuid],
      limit: 1,
    );
    return rows.isEmpty ? null : Animal.fromMap(rows.first);
  }

  Future<Animal> saveCow(Animal animal) async {
    final stamped = animal.copyWith(
      syncStatus: SyncStatus.pending,
      clientUpdatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert(
      Tables.cow,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return stamped;
  }
}
