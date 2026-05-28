# Backend Tests

## Purpose
Basic API coverage using Node's built-in test runner and Supertest.

## Requirements
- Docker Desktop running
- Dev stack up (`postgres` and `minio` from `dev/docker-compose.yml`)

## Start Dev Stack
From repo root:

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml up -d
```

## Seed Database

```powershell
./dev/init-db.ps1
```

## Run Tests
From repo root:

```bash
docker exec esist-api-dev npm test
```

## Notes
- Tests reset and seed the database before each test.
- Tests use the running Postgres container.
- Current coverage is focused on API routes and behavior (not 100% line coverage).
