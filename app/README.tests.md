# App Tests

## Purpose
Tests cover local database behavior and real API sync flow.

## Requirements
- Docker Desktop running
- Dev stack up and seeded

## Start Dev Stack
From repo root:

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml up -d
```

## Reset Database (Option A - recommended)
Remove the Postgres volume to apply the latest schema:

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml down -v
docker compose --env-file dev/.env -f dev/docker-compose.yml up -d
./dev/init-db.ps1
```

## Run App Tests
From `app/`:

```bash
flutter pub get
flutter test
```

## Notes
- The tests call the real API at `http://localhost:3000`.
- If the API is not running, tests will fail with a connection error.
