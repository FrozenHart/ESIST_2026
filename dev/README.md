# Dev Environment

## Purpose
Local simulation of the cloud environment used by the app:
- PostgreSQL 16 for the cloud database.
- MinIO (S3-compatible) for image storage.
- Node API to receive data, upload images, and return download URLs.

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
