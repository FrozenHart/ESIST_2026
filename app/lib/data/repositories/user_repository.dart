import 'package:sqflite_common/sqlite_api.dart';

import '../../models/sync_status.dart';
import '../../models/user.dart';
import '../local/table_spec.dart';

/// Reads/writes the local `users` table. New/updated rows are stamped PENDING so
/// the [SyncService] pushes them to the cloud.
class UserRepository {
  final Database db;
  UserRepository(this.db);

  Future<AppUser?> findByCredentials(String email, String password) async {
    final rows = await db.query(
      Tables.users,
      where: 'email = ? AND password = ?',
      whereArgs: [email, password],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<bool> existsByEmail(String email) async {
    final rows = await db.query(
      Tables.users,
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<AppUser?> getById(String uid) async {
    final rows = await db.query(
      Tables.users,
      where: 'uid = ?',
      whereArgs: [uid],
      limit: 1,
    );
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser> createUser(AppUser user) async {
    final stamped = user.copyWith(
      syncStatus: SyncStatus.pending,
      clientUpdatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await db.insert(
      Tables.users,
      stamped.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return stamped;
  }
}
