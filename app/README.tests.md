# App Tests (local DB + API sync)

How to run the tests for the Flutter app described in the root [`README.md`](../README.md).

## What is covered

| Test file | What it verifies | Runner |
|-----------|------------------|--------|
| `test/sync/conflict_resolver_test.dart` | Conflict resolution (README §Sync Flow step 3): newer `client_updated_at` wins, ties keep local, new rows are unioned. | pure Dart |
| `test/sync/sync_service_test.dart` | The full sync engine against a fake `ApiClient` + in-memory store: push marks rows `SYNCED`, pull unions/merges cloud rows, `lastSyncAt` advances, images upload. | pure Dart |
| `test/data/cow_repository_test.dart` | The real SQLite schema + a repository (`getCowsByFarm`, PENDING stamping) on an in-memory database. | `sqflite_common_ffi` |
| `test/widget_test.dart` | The `SyncStatusCard` front-end component (pending / synced / syncing states). | Flutter |

The data layer is deliberately split so the sync engine and repositories don't depend on
the Flutter-coupled `sqflite` plugin — they use the pure-Dart `sqflite_common` interfaces and
the Flutter-free `lib/data/local/{table_spec,schema}.dart`. That keeps the sync logic unit
testable on the Dart VM.

## Run everything (Flutter)

```bash
flutter pub get
flutter test
```

## Run the Flutter-free unit tests on the Dart VM

The conflict-resolver, sync-engine and repository tests need no Flutter engine, so they can run
under the faster `dart test` (handy in CI or where the Flutter test engine is unavailable):

```bash
dart test test/sync test/data
```

## Real API sync

By default the app talks to an in-memory **mock cloud** (`MockApiClient`) because no backend is
deployed yet — this is controlled by `lib/config/api_config.dart`:

```dart
static const bool useMockApi = true;          // ← set to false to use the real backend
static const String baseUrl = 'https://api.precision-livestock.example';
```

The real client (`HttpApiClient`) targets the endpoints from the root README:
`POST /sync/push`, `GET /sync/pull`, `POST /records/:recordId/image`.

To test against a live backend, set `useMockApi = false`, point `baseUrl` at the server, and
exercise the flow from the UI (Definições → "Sincronizar agora") or wire an integration test
that injects an `HttpApiClient` into `SyncService`.

## Static analysis

```bash
dart analyze lib test     # or: flutter analyze
```
