import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:precision_livestock/services/api_client.dart';
import 'package:precision_livestock/services/local_db.dart';
import 'package:precision_livestock/services/sync_service.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('sync service push + pull with real API', () async {
    final dbService = LocalDb(inMemory: true);
    final db = await dbService.db;

    await db.insert('users', {
      'uid': 'user-010',
      'name': 'Joao',
      'email': 'joao@example.com',
      'role': 'criador',
    });

    await db.insert('farm', {
      'farm_uuid': 'farm-010',
      'ownerUid': 'user-010',
      'farm_name': 'New Farm',
      'location': 'West',
    });

    await db.insert('cow', {
      'cow_uuid': 'cow-010',
      'farm_uuid': 'farm-010',
      'breed': 'Angus',
    });

    await db.insert('biometric_record', {
      'record_uuid': 'rec-010',
      'cow_uuid': 'cow-010',
      'measure_a1': 1,
      'measure_a2': 2,
      'measure_a3': 3,
      'measure_a4': 4,
      'measure_b1': 5,
      'measure_b2': 6,
      'capture_timestamp': DateTime.now().toIso8601String(),
      'sync_status': 'PENDING',
      'client_updated_at': DateTime.now().toIso8601String(),
    });

    final api = ApiClient(baseUrl: 'http://localhost:3000');
    final sync = SyncService(api: api, db: db);

    try {
      final pushResult = await sync.push();
      expect(pushResult.containsKey('results'), isTrue);

      final pullResult = await sync.pull('2026-01-01T00:00:00Z');
      expect(pullResult.containsKey('records'), isTrue);
    } on SocketException {
      fail('API not reachable. Ensure dev stack is running.');
    }

    await dbService.close();
  }, timeout: const Timeout(Duration(seconds: 30)));
}
