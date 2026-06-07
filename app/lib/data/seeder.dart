import 'dart:convert';
import 'dart:math';
import 'package:sqflite_common/sqlite_api.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import 'local/table_spec.dart';

/// Seeds the local SQLite database with realistic Portuguese cattle-farm data.
/// Only runs once per DB. Inserts users, farms, cows, and ~350 biometric records.
class DatabaseSeeder {
  static final _rng = Random(42);
  static final _now = DateTime.now();

  static Future<void> seed(Database db, StorageService storage) async {
    final batch = db.batch();

    // ── Users ──────────────────────────────────────────────────────────
    const users = [
      _User('seed-user-1', 'João Silva', 'joao@quintadovale.pt', '123456',
          'criador'),
      _User('seed-user-2', 'Ana Martins', 'ana@tecnico.pt', '123456',
          'tecnico'),
    ];
    for (final u in users) {
      batch.insert(Tables.users, {
        'uid': u.id,
        'name': u.name,
        'email': u.email,
        'password': u.password,
        'role': u.role,
        'sync_status': 'SYNCED',
        'client_updated_at': stamp(0),
      });
    }

    // ── Farms ──────────────────────────────────────────────────────────
    const farms = [
      _Farm('seed-farm-1', 'Quinta do Vale', 'Évora', 'QDV001', 'seed-user-1'),
      _Farm(
          'seed-farm-2', 'Herdade da Serra', 'Castelo Branco', 'SER002',
          'seed-user-1'),
      _Farm(
          'seed-farm-3', 'Monte do Freixo', 'Santarém', 'FRE003',
          'seed-user-1'),
    ];
    for (final f in farms) {
      batch.insert(Tables.farm, {
        'farm_uuid': f.id,
        'ownerUid': f.ownerId,
        'farm_name': f.name,
        'location': f.location,
        'access_code': f.accessCode,
        'access_code_expires_at': null,
        'sync_status': 'SYNCED',
        'client_updated_at': stamp(0),
      });
    }

    // ── Farm Access ────────────────────────────────────────────────────
    batch.insert(Tables.farmAccess, {
      'farm_uuid': 'seed-farm-1',
      'tecnico_uid': 'seed-user-2',
      'granted_at': stamp(-30),
      'sync_status': 'SYNCED',
      'client_updated_at': stamp(0),
    });

    // ── Cows ───────────────────────────────────────────────────────────
    // 30 cows: 10 per farm
    final cowSpecs = <_CowSpec>[
      // Quinta do Vale
      _CowSpec('seed-cow-01', 'Alentejana', 'fêmea', 'carne', 'Pasto Norte',
          'seed-farm-1', -180),
      _CowSpec('seed-cow-02', 'Alentejana', 'fêmea', 'carne', 'Pasto Norte',
          'seed-farm-1', -175),
      _CowSpec('seed-cow-03', 'Alentejana', 'fêmea', 'carne', 'Pasto Sul',
          'seed-farm-1', -160),
      _CowSpec('seed-cow-04', 'Alentejana', 'macho', 'carne', 'Pasto Sul',
          'seed-farm-1', -150),
      _CowSpec('seed-cow-05', 'Alentejana', 'macho', 'carne', 'Pasto Leste',
          'seed-farm-1', -140),
      _CowSpec('seed-cow-06', 'Frisia', 'fêmea', 'leite', 'Estábulo 1',
          'seed-farm-1', -200),
      _CowSpec('seed-cow-07', 'Frisia', 'fêmea', 'leite', 'Estábulo 1',
          'seed-farm-1', -190),
      _CowSpec('seed-cow-08', 'Frisia', 'fêmea', 'leite', 'Estábulo 2',
          'seed-farm-1', -185),
      _CowSpec('seed-cow-09', 'Cruzada', 'fêmea', 'carne', 'Pasto Oeste',
          'seed-farm-1', -120),
      _CowSpec('seed-cow-10', 'Cruzada', 'fêmea', 'carne', 'Pasto Oeste',
          'seed-farm-1', -110),
      // Herdade da Serra
      _CowSpec('seed-cow-11', 'Mirandesa', 'fêmea', 'carne', 'Lameiro 1',
          'seed-farm-2', -170),
      _CowSpec('seed-cow-12', 'Mirandesa', 'fêmea', 'carne', 'Lameiro 1',
          'seed-farm-2', -165),
      _CowSpec('seed-cow-13', 'Mirandesa', 'fêmea', 'carne', 'Lameiro 2',
          'seed-farm-2', -155),
      _CowSpec('seed-cow-14', 'Mirandesa', 'macho', 'carne', 'Lameiro 3',
          'seed-farm-2', -145),
      _CowSpec('seed-cow-15', 'Mirandesa', 'macho', 'carne', 'Lameiro 3',
          'seed-farm-2', -130),
      _CowSpec('seed-cow-16', 'Limousina', 'fêmea', 'carne', 'Montado',
          'seed-farm-2', -160),
      _CowSpec('seed-cow-17', 'Limousina', 'fêmea', 'carne', 'Montado',
          'seed-farm-2', -150),
      _CowSpec('seed-cow-18', 'Limousina', 'macho', 'carne', 'Montado',
          'seed-farm-2', -140),
      _CowSpec('seed-cow-19', 'Limousina', 'macho', 'carne', 'Montado',
          'seed-farm-2', -125),
      _CowSpec('seed-cow-20', 'Charolesa', 'fêmea', 'carne', 'Lameiro 2',
          'seed-farm-2', -135),
      // Monte do Freixo
      _CowSpec('seed-cow-21', 'Barrosã', 'fêmea', 'carne', 'Pasto Alto',
          'seed-farm-3', -180),
      _CowSpec('seed-cow-22', 'Barrosã', 'fêmea', 'carne', 'Pasto Alto',
          'seed-farm-3', -170),
      _CowSpec('seed-cow-23', 'Barrosã', 'fêmea', 'carne', 'Pasto Baixo',
          'seed-farm-3', -160),
      _CowSpec('seed-cow-24', 'Barrosã', 'macho', 'carne', 'Pasto Baixo',
          'seed-farm-3', -150),
      _CowSpec('seed-cow-25', 'Arouquesa', 'fêmea', 'carne', 'Encosta',
          'seed-farm-3', -155),
      _CowSpec('seed-cow-26', 'Arouquesa', 'fêmea', 'carne', 'Encosta',
          'seed-farm-3', -145),
      _CowSpec('seed-cow-27', 'Mertolenga', 'fêmea', 'carne', 'Vale',
          'seed-farm-3', -140),
      _CowSpec('seed-cow-28', 'Mertolenga', 'fêmea', 'carne', 'Vale',
          'seed-farm-3', -130),
      _CowSpec('seed-cow-29', 'Frisia', 'fêmea', 'leite', 'Estábulo',
          'seed-farm-3', -200),
      _CowSpec('seed-cow-30', 'Frisia', 'fêmea', 'leite', 'Estábulo',
          'seed-farm-3', -190),
    ];

    for (final c in cowSpecs) {
      batch.insert(Tables.cow, {
        'cow_uuid': c.id,
        'farm_uuid': c.farmId,
        'breed': c.breed,
        'date_registered': stamp(c.daysAgo),
        'purpose': c.purpose,
        'gender': c.gender,
        'location': c.location,
        'sync_status': 'SYNCED',
        'client_updated_at': stamp(0),
      });
    }

    // Commit users, farms, access, cows
    await batch.commit(noResult: true);

    // ── Biometric Records ──────────────────────────────────────────────
    // 5–20 records per cow, spread over 180 days
    // Active tracking (cows 1-10): 20 records each
    // Moderate (cows 11-20): 10 records each
    // Minimal (cows 21-30): 5 records each
    // Total: ~350

    for (int i = 0; i < cowSpecs.length; i++) {
      final cow = cowSpecs[i];
      final recordCount = i < 10 ? 20 : (i < 20 ? 10 : 5);
      final breedBase = _breedBaseMeasurements(cow.breed, cow.gender);

      for (int r = 0; r < recordCount; r++) {
        // Distribute records over the last 180 days (older first)
        final daysAgo = 180 - (r * 180 ~/ recordCount) + _jitter(5);
        final ts = stamp(-daysAgo);

        // Growth factor: older records = smaller measurements
        final ageFactor =
            (180 - daysAgo) / 180; // 0 (oldest) → 1 (most recent)

        final base = breedBase;
        final a1 = _noise(base.a1 + ageFactor * 3.0, 4);
        final a2 = _noise(base.a2 + ageFactor * 2.5, 3);
        final b1 = _noise(base.b1 + ageFactor * 5.0, 6);

        final isPending = _rng.nextDouble() < 0.15;
        final measures = _buildMeasures(a1, a2, b1);

        // Use raw INSERT to control sync_status precisely
        await db.insert(Tables.record, {
          'record_uuid': 'seed-rec-${cow.id}-$r',
          'cow_uuid': cow.id,
          'measures': jsonEncode(measures),
          'image_path': 'asset',
          'image_key': null,
          'timestamp': ts,
          'sync_status': isPending ? 'PENDING' : 'SYNCED',
          'client_updated_at': isPending ? stamp(0) : ts,
        });
      }
    }

    // Auto-login as João
    await storage.setCurrentUser(AppUser(
      id: 'seed-user-1',
      email: 'joao@quintadovale.pt',
      role: 'criador',
      name: 'João Silva',
    ));
  }

  // ── Helpers ────────────────────────────────────────────────────────

  static int stamp(int daysAgo) =>
      _now.add(Duration(days: daysAgo)).millisecondsSinceEpoch;

  static int _jitter(int maxDays) => _rng.nextInt(maxDays * 2 + 1) - maxDays;

  static double _noise(double base, double spread) =>
      (base + (_rng.nextDouble() - 0.5) * 2 * spread * 2)
          .clamp(base - spread * 2, base + spread * 2);

  static Map<String, dynamic> _buildMeasures(
      double a1, double a2, double b1) {
    return {
      'landmarks': [
        _lm('1', 21.0 + _rng.nextDouble() * 4, 34.0 + _rng.nextDouble() * 3,
            'Garupa', '#f59e0b'),
        _lm('2', 74.0 + _rng.nextDouble() * 3, 31.0 + _rng.nextDouble() * 3,
            'Cernelha', '#10b981'),
        _lm('3', 24.0 + _rng.nextDouble() * 3, 84.0 + _rng.nextDouble() * 3,
            'Pata Traseira', '#3b82f6'),
        _lm('4', 69.0 + _rng.nextDouble() * 3, 84.0 + _rng.nextDouble() * 3,
            'Pata Dianteira', '#8b5cf6'),
        _lm('5', 49.0 + _rng.nextDouble() * 3, 59.0 + _rng.nextDouble() * 3,
            'Centro', '#ef4444'),
        _lm('6', 44.0 + _rng.nextDouble() * 3, 34.0 + _rng.nextDouble() * 3,
            'Lombo', '#06b6d4'),
      ],
      'a1_cm': (a1 * 10).roundToDouble() / 10,
      'a2_cm': (a2 * 10).roundToDouble() / 10,
      'b1_cm': (b1 * 10).roundToDouble() / 10,
    };
  }

  static Map<String, dynamic> _lm(
          String id, double x, double y, String label, String color) =>
      {
        'id': id,
        'x': (x * 10).roundToDouble() / 10,
        'y': (y * 10).roundToDouble() / 10,
        'label': label,
        'color': color,
      };

  static _BreedBase _breedBaseMeasurements(String breed, String gender) {
    final isMale = gender == 'macho';
    switch (breed) {
      case 'Alentejana':
        return _BreedBase(
            a1: isMale ? 146 : 140, a2: isMale ? 141 : 135, b1: isMale ? 200 : 185);
      case 'Mirandesa':
        return _BreedBase(
            a1: isMale ? 140 : 135, a2: isMale ? 135 : 130, b1: isMale ? 188 : 175);
      case 'Frisia':
        return _BreedBase(
            a1: isMale ? 152 : 145, a2: isMale ? 147 : 140, b1: isMale ? 210 : 195);
      case 'Limousina':
        return _BreedBase(
            a1: isMale ? 142 : 138, a2: isMale ? 137 : 133, b1: isMale ? 190 : 178);
      case 'Barrosã':
        return _BreedBase(
            a1: isMale ? 136 : 132, a2: isMale ? 131 : 127, b1: isMale ? 175 : 165);
      case 'Arouquesa':
        return _BreedBase(
            a1: isMale ? 140 : 136, a2: isMale ? 135 : 131, b1: isMale ? 182 : 170);
      case 'Mertolenga':
        return _BreedBase(
            a1: isMale ? 134 : 130, a2: isMale ? 129 : 125, b1: isMale ? 170 : 160);
      case 'Charolesa':
        return _BreedBase(
            a1: isMale ? 146 : 142, a2: isMale ? 141 : 137, b1: isMale ? 200 : 190);
      case 'Cruzada':
        return _BreedBase(
            a1: isMale ? 142 : 138, a2: isMale ? 137 : 133, b1: isMale ? 190 : 180);
      default:
        return _BreedBase(a1: 140, a2: 135, b1: 180);
    }
  }
}

// ── Internal data classes ────────────────────────────────────────────

class _User {
  final String id;
  final String name;
  final String email;
  final String password;
  final String role;
  const _User(this.id, this.name, this.email, this.password, this.role);
}

class _Farm {
  final String id;
  final String name;
  final String location;
  final String accessCode;
  final String ownerId;
  const _Farm(
      this.id, this.name, this.location, this.accessCode, this.ownerId);
}

class _CowSpec {
  final String id;
  final String breed;
  final String gender;
  final String purpose;
  final String location;
  final String farmId;
  final int daysAgo; // registration
  const _CowSpec(this.id, this.breed, this.gender, this.purpose,
      this.location, this.farmId, this.daysAgo);
}

class _BreedBase {
  final double a1;
  final double a2;
  final double b1;
  const _BreedBase(
      {required this.a1, required this.a2, required this.b1});
}
