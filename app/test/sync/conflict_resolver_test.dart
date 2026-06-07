import 'package:test/test.dart';
import 'package:precision_livestock/data/sync/conflict_resolver.dart';

void main() {
  group('mergeRemote (README §Sync Flow step 3)', () {
    Map<String, Object?> row(int updatedAt, {String breed = 'x'}) => {
          'cow_uuid': 'c1',
          'breed': breed,
          'client_updated_at': updatedAt,
        };

    test('new cloud row with no local copy is kept (union)', () {
      final remote = row(5, breed: 'remote');
      expect(mergeRemote(null, remote), remote);
    });

    test('newer remote wins over older local', () {
      final result = mergeRemote(row(1, breed: 'local'), row(9, breed: 'remote'));
      expect(result, isNotNull);
      expect(result!['breed'], 'remote');
    });

    test('older remote loses to newer local (returns null)', () {
      expect(mergeRemote(row(9, breed: 'local'), row(1, breed: 'remote')), isNull);
    });

    test('equal timestamps keep the local copy (returns null)', () {
      expect(mergeRemote(row(5, breed: 'local'), row(5, breed: 'remote')), isNull);
    });

    test('missing client_updated_at is treated as 0', () {
      final remote = {'cow_uuid': 'c1', 'breed': 'remote'};
      // local has a real timestamp → local wins.
      expect(mergeRemote(row(3), remote), isNull);
      // both missing → tie → local wins.
      expect(mergeRemote({'cow_uuid': 'c1'}, remote), isNull);
    });
  });

  group('pkOf', () {
    test('single-column key', () {
      expect(pkOf({'cow_uuid': 'c1'}, ['cow_uuid']), 'c1');
    });

    test('composite key joins columns', () {
      final row = {'farm_uuid': 'f1', 'tecnico_uid': 't9'};
      expect(pkOf(row, ['farm_uuid', 'tecnico_uid']), 'f1|t9');
    });
  });
}
