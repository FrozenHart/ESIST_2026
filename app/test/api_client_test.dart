import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:precision_livestock/services/api_client.dart';

void main() {
  test('api client can pull from real API', () async {
    final client = ApiClient(baseUrl: 'http://localhost:3000');

    try {
      final result = await client.pullSync(
        since: '2026-01-01T00:00:00Z',
        datasets: 'users,farms,cows,records',
        limit: 5,
      );

      expect(result.containsKey('users'), isTrue);
      expect(result.containsKey('farms'), isTrue);
      expect(result.containsKey('cows'), isTrue);
      expect(result.containsKey('records'), isTrue);
    } on SocketException {
      fail('API not reachable. Ensure dev stack is running.');
    }
  }, timeout: const Timeout(Duration(seconds: 20)));
}
