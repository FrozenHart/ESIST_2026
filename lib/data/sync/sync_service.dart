import 'dart:io';

import '../local/table_spec.dart';
import '../remote/api_client.dart';
import '../remote/sync_models.dart';
import 'conflict_resolver.dart';
import 'local_store.dart';

/// Stores the `lastSyncAt` checkpoint (README §Sync Flow step 2 — "Track lastSyncAt
/// locally"). Implemented by the preferences layer; faked in tests.
abstract class SyncCheckpoint {
  int get lastSyncAt;
  Future<void> setLastSyncAt(int value);
}

/// Outcome of a sync run, surfaced to the UI.
class SyncResult {
  final bool ok;
  final int pushed;
  final int pulled;
  final int imagesUploaded;
  final Object? error;

  const SyncResult({
    required this.ok,
    this.pushed = 0,
    this.pulled = 0,
    this.imagesUploaded = 0,
    this.error,
  });
}

/// Orchestrates the README "Sync Flow" and "Image Sync":
/// push pending rows → upload images → pull cloud updates (with conflict
/// resolution / union) → download missing images → advance `lastSyncAt`.
class SyncService {
  final LocalStore store;
  final ApiClient api;
  final SyncCheckpoint checkpoint;
  final List<TableSpec> specs;

  SyncService({
    required this.store,
    required this.api,
    required this.checkpoint,
    this.specs = Tables.syncSpecs,
  });

  Future<SyncResult> sync() async {
    try {
      final pushed = await _pushPending();
      final imagesUploaded = await _pushImages();
      final pulled = await _pull();
      return SyncResult(
        ok: true,
        pushed: pushed,
        pulled: pulled,
        imagesUploaded: imagesUploaded,
      );
    } catch (e) {
      return SyncResult(ok: false, error: e);
    }
  }

  /// Step 1 — collect PENDING rows from every table, send them in one request,
  /// mark them SYNCED on success.
  Future<int> _pushPending() async {
    final pendingByDataset = <String, List<Row>>{};
    var count = 0;
    for (final spec in specs) {
      final rows = await store.pendingRows(spec.table);
      if (rows.isNotEmpty) {
        pendingByDataset[spec.dataset] = rows;
        count += rows.length;
      }
    }
    if (pendingByDataset.isEmpty) return 0;

    final response = await api.push(SyncPushRequest(datasets: pendingByDataset));
    if (!response.ok) return 0;

    for (final spec in specs) {
      final rows = pendingByDataset[spec.dataset];
      if (rows != null) {
        await store.markSynced(spec.table, spec.primaryKey, rows);
      }
    }
    return count;
  }

  /// Image Sync (push) — records with a local image but no `image_key` get the
  /// image uploaded; store the returned key and set status to SYNCED.
  Future<int> _pushImages() async {
    var count = 0;
    final records = await store.allRows(Tables.record);
    for (final record in records) {
      final key = record['image_key'];
      final path = record['image_path'] as String?;
      final hasKey = key is String && key.isNotEmpty;
      if (!hasKey && _isLocalImage(path)) {
        final upload =
            await api.uploadImage(record['record_uuid'] as String, path!);
        final updated = Row.from(record)
          ..['image_key'] = upload.imageKey
          ..['sync_status'] = 'SYNCED';
        await store.upsertRows(Tables.record, [updated]);
        count++;
      }
    }
    return count;
  }

  /// Step 2 — pull cloud changes since `lastSyncAt`, merge with conflict
  /// resolution (union + newer-wins), then download any missing images.
  Future<int> _pull() async {
    final response = await api.pull(
      since: checkpoint.lastSyncAt,
      datasets: specs.map((s) => s.dataset).toList(),
    );

    var count = 0;
    for (final spec in specs) {
      final remoteRows = response.datasets[spec.dataset] ?? const [];
      if (remoteRows.isEmpty) continue;

      final localByPk =
          indexByPk(await store.allRows(spec.table), spec.primaryKey);
      final toWrite = <Row>[];
      for (final remote in remoteRows) {
        final merged = mergeRemote(localByPk[pkOf(remote, spec.primaryKey)], remote);
        if (merged != null) toWrite.add(merged);
      }
      if (toWrite.isNotEmpty) {
        await store.upsertRows(spec.table, toWrite);
        count += toWrite.length;
        if (spec.table == Tables.record) {
          await _pullImages(spec, toWrite);
        }
      }
    }

    await checkpoint.setLastSyncAt(response.serverTime);
    return count;
  }

  /// Image Sync (pull) — when a record has an `image_key`/`download_url` but no
  /// cached local file, download it and update `image_path`.
  Future<void> _pullImages(TableSpec spec, List<Row> records) async {
    for (final record in records) {
      final url = record['download_url'];
      final path = record['image_path'] as String?;
      if (url is String && url.isNotEmpty && !_localFileExists(path)) {
        final localPath = await api.downloadImage(url);
        final updated = Row.from(record)..['image_path'] = localPath;
        await store.upsertRows(spec.table, [updated]);
      }
    }
  }

  bool _isLocalImage(String? path) =>
      path != null && path.isNotEmpty && path != 'asset';

  bool _localFileExists(String? path) {
    if (!_isLocalImage(path)) return false;
    try {
      return File(path!).existsSync();
    } catch (_) {
      return false;
    }
  }
}
