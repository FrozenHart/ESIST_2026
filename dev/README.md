# Dev Environment

## Purpose
Local simulation of the cloud environment used by the app:
- PostgreSQL 16 for the cloud database.
- MinIO (S3-compatible) for image storage.
- Node API to receive data, upload images, and return download URLs.

## Database Overview
Core tables:
- `users` (uid, role: criador|tecnico)
- `farm` (ownerUid, access_code, access_code_expires_at)
- `farm_access` (farm_uuid, tecnico_uid)
- `cow` (farm_uuid)
- `biometric_record` (cow_uuid, measures, image_key)

Access model:
- Criador sees farms they own.
- Tecnico can access farms after redeeming a valid access code.
- Access codes can be rotated and expire.

## Data Flow
1) App creates biometric records locally (SQLite) and stores local image paths.
2) App syncs to API:
   - `POST /records` creates a cloud record.
   - `POST /records/:recordId/image` uploads the image file.
3) API stores the image in MinIO and saves the object key in
   `biometric_record.image_key` (Postgres).
4) App pulls records from the API:
   - `GET /records/:recordId` returns record data + a short-lived
     pre-signed download URL.
5) App downloads the image using the URL and maps it into the local cache DB.

Only the API accesses MinIO directly.

## App Connection (Backend -> Frontend)
Recommended architecture for the Flutter app:

1) Local database (SQLite)
   - Mirror the cloud schema locally.
   - Add `sync_status` and `client_updated_at` for sync control.

2) API client layer
   - `POST /sync/push` to send local changes.
   - `GET /sync/pull` to fetch cloud changes.
   - `POST /records/:recordId/image` to upload images.

3) Sync engine
   - On app start and on connectivity, push pending rows then pull updates.
   - Conflict strategy: keep newer data, merge new rows from either side.

4) UI access to local data
   - Read from SQLite for all screens.
   - Provide repository methods like:
     - `getFarmsForUser(userId)`
     - `getCowsByFarm(farmId)`
     - `getRecordsByCow(cowId)`

## Access Control
- Users have roles: `criador` (creator) and `tecnico` (technician).
- Each farm has an `access_code` with an expiration date.
- Technicians gain access by submitting the farm access code.
- Access is stored in `farm_access` (many technicians per farm).

## Start

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml up -d
```

## Stop

```bash
docker compose --env-file dev/.env -f dev/docker-compose.yml down
```

## Services and Ports
- Postgres: `localhost:5432`
- MinIO API: `localhost:9000`
- MinIO Console: `localhost:9001`
- API: `localhost:3000`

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

## API Examples

### Health
```bash
curl http://localhost:3000/health
```

### Create a Record
```bash
curl -X POST http://localhost:3000/records \
  -H "Content-Type: application/json" \
  -d "{\"cow_uuid\":\"cow-1\",\"measure_a1\":1,\"measure_a2\":1,\"measure_a3\":1,\"measure_a4\":1,\"measure_b1\":1,\"measure_b2\":1}"
```

### Upload an Image
```bash
curl -X POST http://localhost:3000/records/<record_uuid>/image \
  -F "file=@path/to/image.jpg"
```

### Fetch a Record
```bash
curl http://localhost:3000/records/<record_uuid>
```

## Access Code

### Rotate Farm Access Code
```bash
curl -X POST http://localhost:3000/farm/farm-001/access-code \
  -H "Content-Type: application/json" \
  -d "{\"expires_in_days\":30}"
```

### Redeem Access Code (Tecnico)
```bash
curl -X POST http://localhost:3000/farm/access \
  -H "Content-Type: application/json" \
  -d "{\"access_code\":\"GV-ACCESS-001\",\"tecnico_uid\":\"tech-001\"}"
```

### List Farms for Tecnico
```bash
curl http://localhost:3000/farm/tecnico/tech-001
```

## Sync

### Push Records
```bash
curl -X POST http://localhost:3000/sync/push \
  -H "Content-Type: application/json" \
  -d "{\"users\":[{\"uid\":\"user-010\",\"name\":\"Joao\",\"email\":\"joao@example.com\",\"role\":\"criador\"}],\"farms\":[{\"farm_uuid\":\"farm-010\",\"ownerUid\":\"user-010\",\"farm_name\":\"New Farm\"}],\"cows\":[{\"cow_uuid\":\"cow-010\",\"farm_uuid\":\"farm-010\"}],\"records\":[{\"record_uuid\":\"rec-100\",\"cow_uuid\":\"cow-010\",\"measure_a1\":1,\"measure_a2\":1,\"measure_a3\":1,\"measure_a4\":1,\"measure_b1\":1,\"measure_b2\":1,\"client_updated_at\":\"2026-01-01T00:00:00Z\"}]}"
```

### Pull Records
```bash
curl "http://localhost:3000/sync/pull?since=2026-01-01T00:00:00Z&limit=200&datasets=users,farms,cows,records"
```

## Sync Mock
Run a quick end-to-end check (record + image upload + fetch):

```bash
docker exec -it esist-api-dev npm run sync-mock
```

Before running, replace the placeholder image with a real file:

```bash
copy /y "path\to\image.jpg" "dev\server\scripts\sample.jpg"
```

Optional env vars:
- `API_BASE` (default: http://localhost:3000)
- `IMAGE_PATH` (default: dev/server/scripts/sample.jpg)

## Local SQLite Notes
- Schema: `database/database_local.sql`
- Seed data: `database/populate_local.sql`
