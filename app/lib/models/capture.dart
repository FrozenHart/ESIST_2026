import 'dart:convert';
import 'landmark.dart';
import 'sync_status.dart';

/// Mirrors the cloud `biometric_record` table (README §Local Database):
/// record_uuid, cow_uuid, measures, image_path, image_key (+ sync fields).
///
/// The biometric landmarks and any derived estimates are stored together in the
/// `measures` JSON column. `synced` is kept as a convenience getter so existing
/// widgets that read `capture.synced` continue to work.
class Capture {
  final String id; // record_uuid
  final String animalId; // cow_uuid
  final String imageData; // image_path (local file path, or 'asset')
  final String? imageKey; // cloud object key, set after upload
  final List<LandmarkPoint> landmarks;
  final SyncStatus syncStatus;
  final int timestamp;
  final int clientUpdatedAt;

  Capture({
    required this.id,
    required this.animalId,
    required this.imageData,
    this.imageKey,
    required this.landmarks,
    required this.syncStatus,
    required this.timestamp,
    this.clientUpdatedAt = 0,
  });

  /// Convenience flag for the UI (dashboard / settings).
  bool get synced => syncStatus == SyncStatus.synced;

  /// Everything stored in the `measures` column / sent to the cloud.
  Map<String, dynamic> get measures => {
        'landmarks': landmarks.map((l) => l.toJson()).toList(),
      };

  Capture copyWith({
    String? imageData,
    String? imageKey,
    SyncStatus? syncStatus,
    int? clientUpdatedAt,
  }) {
    return Capture(
      id: id,
      animalId: animalId,
      imageData: imageData ?? this.imageData,
      imageKey: imageKey ?? this.imageKey,
      landmarks: landmarks,
      syncStatus: syncStatus ?? this.syncStatus,
      timestamp: timestamp,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'record_uuid': id,
        'cow_uuid': animalId,
        'measures': jsonEncode(measures),
        'image_path': imageData,
        'image_key': imageKey,
        'timestamp': timestamp,
        'sync_status': syncStatus.dbValue,
        'client_updated_at': clientUpdatedAt,
      };

  factory Capture.fromMap(Map<String, Object?> m) {
    final raw = m['measures'];
    final measures = (raw is String && raw.isNotEmpty)
        ? jsonDecode(raw) as Map<String, dynamic>
        : <String, dynamic>{};
    final lms = (measures['landmarks'] as List?) ?? const [];
    return Capture(
      id: m['record_uuid'] as String,
      animalId: (m['cow_uuid'] as String?) ?? '',
      imageData: (m['image_path'] as String?) ?? '',
      imageKey: m['image_key'] as String?,
      landmarks: lms
          .map((l) => LandmarkPoint.fromJson(l as Map<String, dynamic>))
          .toList(),
      syncStatus: SyncStatus.fromDb(m['sync_status']),
      timestamp: (m['timestamp'] as num?)?.toInt() ?? 0,
      clientUpdatedAt: (m['client_updated_at'] as num?)?.toInt() ?? 0,
    );
  }
}
