# Dev Environment

## Purpose
Run a local PostgreSQL 16 container for the cloud database while the Android
app uses SQLite locally.

## Start

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml up -d
```

## Stop

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml down
```

## Connection Details (Android Emulator)
- Host: 10.0.2.2
- Port: 5432
- Database: esist_dev
- User: esist
- Password: esist_dev_pw

## Initialize Schema and Seed Data

```bash
docker exec -i esist-postgres-dev psql -U esist -d esist_dev < database/database_cloud.sql
docker exec -i esist-postgres-dev psql -U esist -d esist_dev < database/populate_cloud.sql
```

## Initialize with Script (PowerShell)

```powershell
./dev/init-db.ps1
```

## Local SQLite Notes
- Schema: database/database_local.sql
- Seed data: database/populate_local.sql
