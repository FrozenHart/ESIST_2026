import 'sync_status.dart';

/// Mirrors the cloud `farm` table (README §Local Database):
/// farm_uuid, ownerUid, farm_name, location, access_code, access_code_expires_at.
/// UI-facing field names (`id`, `name`, `criadorId`, `accessCode`) are preserved so
/// existing screens keep working; [toMap]/[fromMap] map them to the README columns.
class FarmLocation {
  final String id; // farm_uuid
  final String name; // farm_name
  final String criadorId; // ownerUid
  final String accessCode;
  final String? location;
  final int? accessCodeExpiresAt;
  final SyncStatus syncStatus;
  final int clientUpdatedAt;

  FarmLocation({
    required this.id,
    required this.name,
    required this.criadorId,
    required this.accessCode,
    this.location,
    this.accessCodeExpiresAt,
    this.syncStatus = SyncStatus.pending,
    this.clientUpdatedAt = 0,
  });

  FarmLocation copyWith({
    String? name,
    String? location,
    int? accessCodeExpiresAt,
    SyncStatus? syncStatus,
    int? clientUpdatedAt,
  }) {
    return FarmLocation(
      id: id,
      name: name ?? this.name,
      criadorId: criadorId,
      accessCode: accessCode,
      location: location ?? this.location,
      accessCodeExpiresAt: accessCodeExpiresAt ?? this.accessCodeExpiresAt,
      syncStatus: syncStatus ?? this.syncStatus,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'farm_uuid': id,
        'ownerUid': criadorId,
        'farm_name': name,
        'location': location,
        'access_code': accessCode,
        'access_code_expires_at': accessCodeExpiresAt,
        'sync_status': syncStatus.dbValue,
        'client_updated_at': clientUpdatedAt,
      };

  factory FarmLocation.fromMap(Map<String, Object?> m) => FarmLocation(
        id: m['farm_uuid'] as String,
        name: (m['farm_name'] as String?) ?? '',
        criadorId: (m['ownerUid'] as String?) ?? '',
        accessCode: (m['access_code'] as String?) ?? '',
        location: m['location'] as String?,
        accessCodeExpiresAt: (m['access_code_expires_at'] as num?)?.toInt(),
        syncStatus: SyncStatus.fromDb(m['sync_status']),
        clientUpdatedAt: (m['client_updated_at'] as num?)?.toInt() ?? 0,
      );
}
