import 'sync_status.dart';

/// Mirrors the cloud `cow` table (README §Local Database):
/// cow_uuid, farm_uuid, breed, date_registered. The app-specific columns
/// (purpose, gender, location) are kept so no UI feature is lost.
class Animal {
  final String id; // cow_uuid
  final String purpose; // 'milk' or 'meat'
  final String gender; // 'macho' or 'fêmea'
  final String breed;
  final String location; // pasture / farm name (UI grouping)
  final String? farmUuid; // link to farm
  final int createdAt; // date_registered
  final SyncStatus syncStatus;
  final int clientUpdatedAt;

  Animal({
    required this.id,
    required this.purpose,
    required this.gender,
    required this.breed,
    required this.location,
    this.farmUuid,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.clientUpdatedAt = 0,
  });

  Animal copyWith({
    SyncStatus? syncStatus,
    int? clientUpdatedAt,
  }) {
    return Animal(
      id: id,
      purpose: purpose,
      gender: gender,
      breed: breed,
      location: location,
      farmUuid: farmUuid,
      createdAt: createdAt,
      syncStatus: syncStatus ?? this.syncStatus,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    );
  }

  Map<String, Object?> toMap() => {
        'cow_uuid': id,
        'farm_uuid': farmUuid,
        'breed': breed,
        'date_registered': createdAt,
        'purpose': purpose,
        'gender': gender,
        'location': location,
        'sync_status': syncStatus.dbValue,
        'client_updated_at': clientUpdatedAt,
      };

  factory Animal.fromMap(Map<String, Object?> m) => Animal(
        id: m['cow_uuid'] as String,
        purpose: (m['purpose'] as String?) ?? '',
        gender: (m['gender'] as String?) ?? '',
        breed: (m['breed'] as String?) ?? '',
        location: (m['location'] as String?) ?? '',
        farmUuid: m['farm_uuid'] as String?,
        createdAt: (m['date_registered'] as num?)?.toInt() ?? 0,
        syncStatus: SyncStatus.fromDb(m['sync_status']),
        clientUpdatedAt: (m['client_updated_at'] as num?)?.toInt() ?? 0,
      );
}
