import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:precision_livestock/services/local_db.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('local db creates tables and inserts data', () async {
    final dbService = LocalDb(inMemory: true);
    final db = await dbService.db;

    await db.insert('users', {
      'uid': 'user-001',
      'name': 'Ana',
      'email': 'ana@example.com',
      'role': 'criador',
    });

    await db.insert('farm', {
      'farm_uuid': 'farm-001',
      'ownerUid': 'user-001',
      'farm_name': 'Green Valley',
      'location': 'North',
    });

    final users = await db.query('users');
    final farms = await db.query('farm');

    expect(users.length, 1);
    expect(farms.length, 1);

    await dbService.close();
  });
}
