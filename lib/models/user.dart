import 'sync_status.dart';

/// Mirrors the cloud `users` table (README §Local Database): uid, name, email, role.
/// `password` is kept locally for the offline auth flow; sync fields track cloud state.
class AppUser {
  final String id; // uid
  final String? name;
  final String email;
  final String? password;
  final String role; // 'criador' or 'tecnico'
  final SyncStatus syncStatus;
  final int clientUpdatedAt;

  AppUser({
    required this.id,
    this.name,
    required this.email,
    this.password,
    required this.role,
    this.syncStatus = SyncStatus.pending,
    this.clientUpdatedAt = 0,
  });

  AppUser copyWith({
    String? name,
    SyncStatus? syncStatus,
    int? clientUpdatedAt,
  }) {
    return AppUser(
      id: id,
      name: name ?? this.name,
      email: email,
      password: password,
      role: role,
      syncStatus: syncStatus ?? this.syncStatus,
      clientUpdatedAt: clientUpdatedAt ?? this.clientUpdatedAt,
    );
  }

  /// Row shape used by SQLite and the cloud API (README `users` columns).
  Map<String, Object?> toMap() => {
        'uid': id,
        'name': name,
        'email': email,
        'role': role,
        'password': password,
        'sync_status': syncStatus.dbValue,
        'client_updated_at': clientUpdatedAt,
      };

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
        id: m['uid'] as String,
        name: m['name'] as String?,
        email: (m['email'] as String?) ?? '',
        password: m['password'] as String?,
        role: (m['role'] as String?) ?? 'criador',
        syncStatus: SyncStatus.fromDb(m['sync_status']),
        clientUpdatedAt: (m['client_updated_at'] as num?)?.toInt() ?? 0,
      );
}
