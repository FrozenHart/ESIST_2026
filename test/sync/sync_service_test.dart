import 'package:test/test.dart';
import 'package:precision_livestock/data/local/table_spec.dart';
import 'package:precision_livestock/data/remote/api_client.dart';
import 'package:precision_livestock/data/remote/sync_models.dart';
import 'package:precision_livestock/data/sync/local_store.dart';
import 'package:precision_livestock/data/sync/sync_service.dart';

/// In-memory [LocalStore] so the sync engine can be tested without native SQLite.
class FakeLocalStore implements LocalStore {
  final Map<String, List<String>> pks;
  final Map<String, List<Row>> tables = {};
  FakeLocalStore(this.pks);

  void seed(String table, List<Row> rows) {
    tables.putIfAbsent(table, () => []).addAll(rows.map((r) => Row.from(r)));
  }

  String _key(String table, Row r) => pks[table]!.map((c) => '${r[c]}').join('|');

  @override
  Future<List<Row>> pendingRows(String table) async => (tables[table] ?? const [])
      .where((r) => r['sync_status'] == 'PENDING')
      .map((r) => Row.from(r))
      .toList();

  @override
  Future<List<Row>> allRows(String table) async =>
      (tables[table] ?? const []).map((r) => Row.from(r)).toList();

  @override
  Future<void> upsertRows(String table, List<Row> rows) async {
    final t = tables.putIfAbsent(table, () => []);
    for (final row in rows) {
      final k = _key(table, row);
      t.removeWhere((r) => _key(table, r) == k);
      t.add(Row.from(row));
    }
  }

  @override
  Future<void> markSynced(String table, List<String> pkColumns, List<Row> rows) async {
    final t = tables[table] ?? const [];
    for (final row in rows) {
      final k = pkColumns.map((c) => '${row[c]}').join('|');
      for (final stored in t) {
        if (pkColumns.map((c) => '${stored[c]}').join('|') == k) {
          stored['sync_status'] = 'SYNCED';
        }
      }
    }
  }
}

/// Records what was pushed and returns a programmed pull response.
class FakeApiClient implements ApiClient {
  SyncPushRequest? lastPush;
  final SyncPullResponse pullResponse;
  final int serverTime;
  final List<String> uploadedRecordIds = [];

  FakeApiClient({SyncPullResponse? pull, this.serverTime = 1000})
      : pullResponse = pull ?? const SyncPullResponse(datasets: {}, serverTime: 1000);

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    lastPush = request;
    return SyncPushResponse(ok: true, serverTime: serverTime);
  }

  @override
  Future<SyncPullResponse> pull({required int since, required List<String> datasets}) async =>
      pullResponse;

  @override
  Future<ImageUploadResponse> uploadImage(String recordId, String imagePath) async {
    uploadedRecordIds.add(recordId);
    return ImageUploadResponse(imageKey: 'cloud/$recordId');
  }

  @override
  Future<String> downloadImage(String downloadUrl) async => downloadUrl;
}

class FakeCheckpoint implements SyncCheckpoint {
  @override
  int lastSyncAt = 0;
  @override
  Future<void> setLastSyncAt(int value) async => lastSyncAt = value;
}

void main() {
  final pks = {for (final s in Tables.syncSpecs) s.table: s.primaryKey};

  SyncService build(FakeLocalStore store, FakeApiClient api, [FakeCheckpoint? cp]) =>
      SyncService(store: store, api: api, checkpoint: cp ?? FakeCheckpoint());

  group('SyncService.sync — push (README §Sync Flow step 1)', () {
    test('sends pending rows and marks them SYNCED', () async {
      final store = FakeLocalStore(pks)
        ..seed(Tables.cow, [
          {'cow_uuid': 'c1', 'breed': 'Minhota', 'sync_status': 'PENDING', 'client_updated_at': 10},
        ]);
      final api = FakeApiClient();

      final result = await build(store, api).sync();

      expect(result.ok, isTrue);
      expect(result.pushed, 1);
      expect(api.lastPush!.datasets['cows']!.length, 1);
      final cows = await store.allRows(Tables.cow);
      expect(cows.single['sync_status'], 'SYNCED');
    });
  });

  group('SyncService.sync — pull + conflict resolution (README §Sync Flow steps 2-3)', () {
    test('unions a brand-new cloud row and advances lastSyncAt', () async {
      final store = FakeLocalStore(pks);
      final api = FakeApiClient(
        pull: SyncPullResponse(datasets: {
          'cows': [
            {'cow_uuid': 'c2', 'breed': 'Arouquesa', 'sync_status': 'SYNCED', 'client_updated_at': 5},
          ],
        }, serverTime: 2000),
      );
      final cp = FakeCheckpoint();

      final result = await build(store, api, cp).sync();

      final cows = await store.allRows(Tables.cow);
      expect(cows.length, 1);
      expect(cows.single['breed'], 'Arouquesa');
      expect(result.pulled, 1);
      expect(cp.lastSyncAt, 2000);
    });

    test('keeps the newer local copy when the cloud copy is older', () async {
      final store = FakeLocalStore(pks)
        ..seed(Tables.cow, [
          {'cow_uuid': 'c1', 'breed': 'local-new', 'sync_status': 'SYNCED', 'client_updated_at': 50},
        ]);
      final api = FakeApiClient(
        pull: SyncPullResponse(datasets: {
          'cows': [
            {'cow_uuid': 'c1', 'breed': 'cloud-old', 'sync_status': 'SYNCED', 'client_updated_at': 5},
          ],
        }, serverTime: 100),
      );

      await build(store, api).sync();

      final cows = await store.allRows(Tables.cow);
      expect(cows.single['breed'], 'local-new');
    });

    test('overwrites the local copy when the cloud copy is newer', () async {
      final store = FakeLocalStore(pks)
        ..seed(Tables.cow, [
          {'cow_uuid': 'c1', 'breed': 'local-old', 'sync_status': 'SYNCED', 'client_updated_at': 5},
        ]);
      final api = FakeApiClient(
        pull: SyncPullResponse(datasets: {
          'cows': [
            {'cow_uuid': 'c1', 'breed': 'cloud-new', 'sync_status': 'SYNCED', 'client_updated_at': 50},
          ],
        }, serverTime: 100),
      );

      await build(store, api).sync();

      final cows = await store.allRows(Tables.cow);
      expect(cows.single['breed'], 'cloud-new');
    });
  });

  group('SyncService.sync — image sync (README §Image Sync)', () {
    test('uploads local images without a key and stores the returned image_key', () async {
      final store = FakeLocalStore(pks)
        ..seed(Tables.record, [
          {
            'record_uuid': 'r1',
            'cow_uuid': 'c1',
            'image_path': '/tmp/cow.jpg',
            'image_key': null,
            'sync_status': 'SYNCED',
            'client_updated_at': 10,
          },
        ]);
      final api = FakeApiClient();

      final result = await build(store, api).sync();

      expect(api.uploadedRecordIds, contains('r1'));
      expect(result.imagesUploaded, 1);
      final records = await store.allRows(Tables.record);
      expect(records.single['image_key'], 'cloud/r1');
    });

    test('does not re-upload an asset placeholder image', () async {
      final store = FakeLocalStore(pks)
        ..seed(Tables.record, [
          {
            'record_uuid': 'r2',
            'cow_uuid': 'c1',
            'image_path': 'asset',
            'image_key': null,
            'sync_status': 'SYNCED',
            'client_updated_at': 10,
          },
        ]);
      final api = FakeApiClient();

      final result = await build(store, api).sync();

      expect(api.uploadedRecordIds, isEmpty);
      expect(result.imagesUploaded, 0);
    });
  });
}
