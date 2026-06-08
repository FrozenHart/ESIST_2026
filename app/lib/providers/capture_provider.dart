import 'dart:async';
import 'package:flutter/material.dart';
import '../models/capture.dart';
import '../data/repositories/record_repository.dart';
import '../data/sync/sync_service.dart';

/// Exposes biometric records (captures) to the UI and drives synchronisation.
/// Keeps an in-memory cache loaded from the [RecordRepository] (SQLite); saving
/// a capture refreshes the cache and kicks off an automatic sync.
class CaptureProvider extends ChangeNotifier {
  final RecordRepository _records;
  final SyncService _sync;
  List<Capture> _captures = [];
  bool _syncing = false;
  int _lastSyncAt = 0;
  SyncResult? _lastSyncResult;
  Timer? _retryTimer;

  CaptureProvider(this._records, this._sync) {
    load();
    _startAutoRetry();
  }

  void _startAutoRetry() {
    _retryTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!_syncing) syncAll();
    });
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  List<Capture> get captures => List.unmodifiable(_captures);
  bool get isSyncing => _syncing;
  int get lastSyncAt => _lastSyncAt;
  bool get lastSyncOk => _lastSyncResult?.ok ?? true;
  String? get lastSyncError {
    final err = _lastSyncResult?.error;
    if (err == null) return null;
    return err is Exception ? err.toString().replaceFirst('Exception: ', '') : err.toString();
  }

  int get pendingSyncCount => _captures.where((c) => !c.synced).length;

  List<Capture> get todaysCaptures {
    final now = DateTime.now();
    final startOfDay = DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    return _captures.where((c) => c.timestamp >= startOfDay).toList();
  }

  List<Capture> getCapturesForAnimal(String animalId) {
    return _captures.where((c) => c.animalId == animalId).toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  Future<void> load() async {
    _captures = await _records.getAllRecords();
    notifyListeners();
  }

  Future<void> saveCapture(Capture capture) async {
    await _records.saveRecord(capture);
    await load();
    // README: "the sync is automatic" — push the new record opportunistically.
    unawaited(syncAll());
  }

  /// Runs the full sync flow (push pending → pull → image sync) and refreshes
  /// the cache so PENDING → SYNCED transitions show in the UI.
  Future<SyncResult> syncAll() async {
    if (_syncing) return const SyncResult(ok: false);
    _syncing = true;
    notifyListeners();
    final result = await _sync.sync();
    _lastSyncResult = result;
    if (result.ok) _lastSyncAt = DateTime.now().millisecondsSinceEpoch;
    await load();
    _syncing = false;
    notifyListeners();
    return result;
  }
}
