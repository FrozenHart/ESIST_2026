import '../local/table_spec.dart';
import '../sync/conflict_resolver.dart';
import 'api_client.dart';
import 'sync_models.dart';

/// An in-memory stand-in for the cloud backend, used while no server is deployed
/// (see `ApiConfig.useMockApi`). It stores pushed rows and echoes them back on
/// pull, so the full sync flow — including PENDING → SYNCED transitions and image
/// keys — runs and is observable end-to-end.
class MockApiClient implements ApiClient {
  final Map<String, List<String>> _pkByDataset;

  /// dataset → (primaryKey string → row)
  final Map<String, Map<String, Row>> _cloud = {};

  MockApiClient({List<TableSpec> specs = Tables.syncSpecs})
      : _pkByDataset = {for (final s in specs) s.dataset: s.primaryKey};

  int _now() => DateTime.now().millisecondsSinceEpoch;

  @override
  Future<SyncPushResponse> push(SyncPushRequest request) async {
    request.datasets.forEach((dataset, rows) {
      final pk = _pkByDataset[dataset] ?? const ['id'];
      final store = _cloud.putIfAbsent(dataset, () => {});
      for (final row in rows) {
        // The cloud always holds rows as SYNCED.
        store[pkOf(row, pk)] = Row.from(row)..['sync_status'] = 'SYNCED';
      }
    });
    return SyncPushResponse(ok: true, serverTime: _now());
  }

  @override
  Future<SyncPullResponse> pull({
    required int since,
    required List<String> datasets,
  }) async {
    final result = <String, List<Row>>{};
    for (final dataset in datasets) {
      final store = _cloud[dataset];
      if (store == null) continue;
      final rows = store.values
          .where((r) => ((r['client_updated_at'] as num?)?.toInt() ?? 0) >= since)
          .map((r) => Row.from(r))
          .toList();
      if (rows.isNotEmpty) result[dataset] = rows;
    }
    return SyncPullResponse(datasets: result, serverTime: _now());
  }

  @override
  Future<ImageUploadResponse> uploadImage(String recordId, String imagePath) async {
    // Simulate object storage returning a stable key for this record's image.
    return ImageUploadResponse(imageKey: 'cloud/records/$recordId.jpg');
  }

  @override
  Future<String> downloadImage(String downloadUrl) async {
    // No real object storage; the local file already exists on this device.
    return downloadUrl;
  }
}
