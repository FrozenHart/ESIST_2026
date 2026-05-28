import 'dart:io';

import 'package:sqflite/sqflite.dart';

import 'api_client.dart';

class SyncService {
  SyncService({required this.api, required this.db});

  final ApiClient api;
  final Database db;

  Future<Map<String, dynamic>> push() async {
    final users = await db.query('users');
    final farms = await db.query('farm');
    final cows = await db.query('cow');
    final records = await db.query(
      'biometric_record',
      where: "sync_status = 'PENDING'",
    );

    final payload = {
      'users': users,
      'farms': farms,
      'cows': cows,
      'records': records,
    };

    return api.pushSync(payload);
  }

  Future<Map<String, dynamic>> pull(String since) async {
    return api.pullSync(since: since);
  }

  Future<void> uploadPendingImages() async {
    final records = await db.query(
      'biometric_record',
      where: "image_path IS NOT NULL AND (image_key IS NULL OR image_key = '')",
    );

    for (final record in records) {
      final recordId = record['record_uuid'] as String;
      final imagePath = record['image_path'] as String;
      final file = File(imagePath);

      if (!file.existsSync()) {
        continue;
      }

      final response = await api.uploadRecordImage(recordId: recordId, file: file);
      final imageKey = response['image_key'] as String?;

      if (imageKey != null) {
        await db.update(
          'biometric_record',
          {'image_key': imageKey, 'sync_status': 'SYNCED'},
          where: 'record_uuid = ?',
          whereArgs: [recordId],
        );
      }
    }
  }
}
