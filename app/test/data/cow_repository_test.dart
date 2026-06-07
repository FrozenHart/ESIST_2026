import 'package:test/test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:precision_livestock/data/local/schema.dart';
import 'package:precision_livestock/data/local/table_spec.dart';
import 'package:precision_livestock/data/repositories/cow_repository.dart';
import 'package:precision_livestock/models/animal.dart';

void main() {
  // Run SQLite on the host VM. Requires the sqlite3 native library; when it is
  // unavailable this test is skipped (the pure sync tests still cover the logic).
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('CowRepository stores cows as PENDING and queries them back', () async {
    Database db;
    try {
      db = await databaseFactory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: schemaVersion,
          onCreate: createSchema,
        ),
      );
    } catch (e) {
      markTestSkipped('sqlite3 native library unavailable on host: $e');
      return;
    }

    final repo = CowRepository(db);
    await repo.saveCow(Animal(
      id: 'c1', purpose: 'milk', gender: 'fêmea', breed: 'Minhota',
      location: 'Quinta A', farmUuid: 'f1', createdAt: 1,
    ));
    await repo.saveCow(Animal(
      id: 'c2', purpose: 'meat', gender: 'macho', breed: 'Barrosã',
      location: 'Quinta B', farmUuid: 'f2', createdAt: 2,
    ));

    expect((await repo.getAllCows()).length, 2);

    final byFarm = await repo.getCowsByFarm('f1');
    expect(byFarm.length, 1);
    expect(byFarm.single.breed, 'Minhota');

    // saveCow stamps rows PENDING so the sync engine pushes them.
    final pending =
        await db.query(Tables.cow, where: "sync_status = 'PENDING'");
    expect(pending.length, 2);

    final fetched = await repo.getCowById('c2');
    expect(fetched, isNotNull);
    expect(fetched!.location, 'Quinta B');

    await db.close();
  });
}
