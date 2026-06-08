import 'dart:convert';
import 'dart:math';
import 'package:sqflite_common/sqlite_api.dart';
import '../services/storage_service.dart';
import '../models/user.dart';
import 'local/table_spec.dart';

/// Seeds the local SQLite database with realistic Portuguese cattle-farm data.
/// Runs once on first launch. Inserts users, 20 farms, 200 cows, and ~3000 records.
class DatabaseSeeder {
  static final _rng = Random(42);
  static final _now = DateTime.now();

  static const int farmsCount = 20;
  static const int cowsPerFarm = 10;
  static const int recordsPerCow = 15;

  static const _farmData = [
    ('Quinta do Vale', 'Évora', 'QDV'),
    ('Herdade da Serra', 'Castelo Branco', 'SER'),
    ('Monte do Freixo', 'Santarém', 'FRE'),
    ('Quinta da Bela Vista', 'Beja', 'BEL'),
    ('Herdade do Montado', 'Portalegre', 'MON'),
    ('Monte Novo', 'Faro', 'NOV'),
    ('Quinta de São Miguel', 'Lisboa', 'MIG'),
    ('Herdade da Ribeira', 'Setúbal', 'RIB'),
    ('Monte da Lua', 'Coimbra', 'LUA'),
    ('Quinta das Flores', 'Braga', 'FLO'),
    ('Herdade do Vale', 'Viana do Castelo', 'VAL'),
    ('Monte Alto', 'Vila Real', 'ALT'),
    ('Quinta Nova', 'Bragança', 'NOV3'),
    ('Herdade da Paz', 'Guarda', 'PAZ'),
    ('Monte do Rio', 'Leiria', 'RIO'),
    ('Quinta do Sol', 'Aveiro', 'SOL'),
    ('Herdade Verde', 'Viseu', 'VER'),
    ('Monte da Estrela', 'Porto', 'EST'),
    ('Quinta do Mar', 'Funchal', 'MAR'),
    ('Herdade do Sul', 'Ponta Delgada', 'SUL'),
  ];

  static const _breeds = [
    'Alentejana', 'Mirandesa', 'Frisia', 'Limousina', 'Barrosã',
    'Arouquesa', 'Mertolenga', 'Charolesa', 'Cruzada',
  ];

  static const _locationsByPurpose = {
    'carne': ['Pasto Norte', 'Pasto Sul', 'Pasto Leste', 'Pasto Oeste', 'Montado', 'Lameiro', 'Encosta', 'Vale'],
    'leite': ['Estábulo 1', 'Estábulo 2', 'Estábulo 3'],
  };

  static Future<void> seed(Database db, StorageService storage) async {
    final batch = db.batch();

    // ── Users ──────────────────────────────────────────────────────────
    const users = [
      _User('seed-user-1', 'João Silva', 'joao@quintadovale.pt', '123456', 'criador'),
      _User('seed-user-2', 'Ana Martins', 'ana@tecnico.pt', '123456', 'tecnico'),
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

    // ── Farms (20) ─────────────────────────────────────────────────────
    final farmIds = <String>[];
    for (int fi = 0; fi < _farmData.length; fi++) {
      final (name, location, code) = _farmData[fi];
      final id = 'seed-farm-${fi + 1}';
      farmIds.add(id);
      batch.insert(Tables.farm, {
        'farm_uuid': id,
        'ownerUid': 'seed-user-1',
        'farm_name': name,
        'location': location,
        'access_code': '$code${(fi + 1).toString().padLeft(3, '0')}',
        'access_code_expires_at': null,
        'sync_status': 'SYNCED',
        'client_updated_at': stamp(0),
      });
    }

    // ── Farm Access ───────────────────────────────────────────────────
    for (int fi = 0; fi < 5 && fi < farmIds.length; fi++) {
      batch.insert(Tables.farmAccess, {
        'farm_uuid': farmIds[fi],
        'tecnico_uid': 'seed-user-2',
        'granted_at': stamp(-30 - fi * 10),
        'sync_status': 'SYNCED',
        'client_updated_at': stamp(0),
      });
    }

    // ── Cows (200: 10 per farm) ───────────────────────────────────────
    final cowList = <Map<String, String>>[];
    int cowIndex = 0;
    for (final farmId in farmIds) {
      for (int ci = 0; ci < cowsPerFarm; ci++) {
        cowIndex++;
        final id = 'seed-cow-${cowIndex.toString().padLeft(3, '0')}';
        final breed = _breeds[_rng.nextInt(_breeds.length)];
        final gender = _rng.nextBool() ? 'fêmea' : 'macho';
        final purpose = (breed == 'Frisia' && _rng.nextDouble() < 0.5) ? 'leite' : 'carne';
        final locations = _locationsByPurpose[purpose]!;
        final location = locations[_rng.nextInt(locations.length)];
        final daysAgo = -(_rng.nextInt(360) + 30);

        cowList.add({'id': id, 'breed': breed, 'gender': gender});

        batch.insert(Tables.cow, {
          'cow_uuid': id,
          'farm_uuid': farmId,
          'breed': breed,
          'date_registered': stamp(daysAgo),
          'purpose': purpose,
          'gender': gender,
          'location': location,
          'sync_status': 'SYNCED',
          'client_updated_at': stamp(0),
        });
      }
    }

    // Commit users, farms, access, cows
    await batch.commit(noResult: true);

    // ── Biometric Records (~3000: 15 per cow) ─────────────────────────
    for (final cow in cowList) {
      final breedBase = _breedBaseMeasurements(cow['breed']!, cow['gender']!);

      for (int r = 0; r < recordsPerCow; r++) {
        final daysAgo = 180 - (r * 180 ~/ recordsPerCow) + _jitter(5);
        final ts = stamp(-daysAgo);
        final ageFactor = (180 - daysAgo) / 180;

        final a1 = _noise(breedBase.a1 + ageFactor * 3.0, 4);
        final a2 = _noise(breedBase.a2 + ageFactor * 2.5, 3);
        final b1 = _noise(breedBase.b1 + ageFactor * 5.0, 6);

        final isPending = _rng.nextDouble() < 0.15;
        final measures = _buildMeasures(a1, a2, b1);

        await db.insert(Tables.record, {
          'record_uuid': 'seed-rec-${cow['id']}-$r',
          'cow_uuid': cow['id'],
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

  static Map<String, dynamic> _buildMeasures(double a1, double a2, double b1) {
    return {
      'landmarks': [
        _lm('1', 21.0 + _rng.nextDouble() * 4, 34.0 + _rng.nextDouble() * 3, 'Garupa', '#f59e0b'),
        _lm('2', 74.0 + _rng.nextDouble() * 3, 31.0 + _rng.nextDouble() * 3, 'Cernelha', '#10b981'),
        _lm('3', 24.0 + _rng.nextDouble() * 3, 84.0 + _rng.nextDouble() * 3, 'Pata Traseira', '#3b82f6'),
        _lm('4', 69.0 + _rng.nextDouble() * 3, 84.0 + _rng.nextDouble() * 3, 'Pata Dianteira', '#8b5cf6'),
        _lm('5', 49.0 + _rng.nextDouble() * 3, 59.0 + _rng.nextDouble() * 3, 'Centro', '#ef4444'),
        _lm('6', 44.0 + _rng.nextDouble() * 3, 34.0 + _rng.nextDouble() * 3, 'Lombo', '#06b6d4'),
      ],
      'a1_cm': (a1 * 10).roundToDouble() / 10,
      'a2_cm': (a2 * 10).roundToDouble() / 10,
      'b1_cm': (b1 * 10).roundToDouble() / 10,
    };
  }

  static Map<String, dynamic> _lm(String id, double x, double y, String label, String color) => {
    'id': id,
    'x': (x * 10).roundToDouble() / 10,
    'y': (y * 10).roundToDouble() / 10,
    'label': label,
    'color': color,
  };

  static _BreedBase _breedBaseMeasurements(String breed, String gender) {
    final isMale = gender == 'macho';
    switch (breed) {
      case 'Alentejana': return _BreedBase(a1: isMale ? 146 : 140, a2: isMale ? 141 : 135, b1: isMale ? 200 : 185);
      case 'Mirandesa': return _BreedBase(a1: isMale ? 140 : 135, a2: isMale ? 135 : 130, b1: isMale ? 188 : 175);
      case 'Frisia': return _BreedBase(a1: isMale ? 152 : 145, a2: isMale ? 147 : 140, b1: isMale ? 210 : 195);
      case 'Limousina': return _BreedBase(a1: isMale ? 142 : 138, a2: isMale ? 137 : 133, b1: isMale ? 190 : 178);
      case 'Barrosã': return _BreedBase(a1: isMale ? 136 : 132, a2: isMale ? 131 : 127, b1: isMale ? 175 : 165);
      case 'Arouquesa': return _BreedBase(a1: isMale ? 140 : 136, a2: isMale ? 135 : 131, b1: isMale ? 182 : 170);
      case 'Mertolenga': return _BreedBase(a1: isMale ? 134 : 130, a2: isMale ? 129 : 125, b1: isMale ? 170 : 160);
      case 'Charolesa': return _BreedBase(a1: isMale ? 146 : 142, a2: isMale ? 141 : 137, b1: isMale ? 200 : 190);
      case 'Cruzada': return _BreedBase(a1: isMale ? 142 : 138, a2: isMale ? 137 : 133, b1: isMale ? 190 : 180);
      default: return _BreedBase(a1: 140, a2: 135, b1: 180);
    }
  }
}

// ── Internal data classes ────────────────────────────────────────────────
class _User {
  final String id;
  final String name;
  final String email;
  final String password;
  final String role;
  const _User(this.id, this.name, this.email, this.password, this.role);
}

class _BreedBase {
  final double a1;
  final double a2;
  final double b1;
  const _BreedBase({required this.a1, required this.a2, required this.b1});
}
