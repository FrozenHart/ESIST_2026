# App Integration Guide

## Purpose
This document explains how the Flutter app should connect to the backend,
how local data is stored, and how to synchronize with the cloud.

## Local Database (SQLite)
Mirror the cloud schema locally so the UI always reads from local storage.

Recommended local tables:
- `users` (uid, name, email, role)
- `farm` (farm_uuid, ownerUid, farm_name, location, access_code, access_code_expires_at)
- `farm_access` (farm_uuid, tecnico_uid, granted_at)
- `cow` (cow_uuid, farm_uuid, breed, date_registered)
- `biometric_record` (record_uuid, cow_uuid, measures, image_path, image_key)

Additional sync fields:
- `sync_status` (PENDING, SYNCED)
- `client_updated_at` (timestamp set by the app)

The UI should always read from SQLite, not directly from the API.

## Backend Connection
Use a dedicated API client layer for all network calls:
- `POST /sync/push`
- `GET /sync/pull`
- `POST /records/:recordId/image`

## Sync Flow
1) Push local changes
   - Collect all rows with `sync_status = PENDING`.
   - Send them in one request to `POST /sync/push`.
   - Mark rows as `SYNCED` on success.

2) Pull cloud updates
   - Track `lastSyncAt` locally.
   - Call `GET /sync/pull?since=<lastSyncAt>&datasets=users,farms,cows,records`.
   - Merge results into SQLite.

3) Conflict resolution
   - If a record exists locally and remotely, compare timestamps.
   - Keep the newer data.
   - Always keep new rows from either side (union).

## Image Sync
Local capture flow:
- Store a local file path in `image_path`.
- On sync, upload the image to `POST /records/:recordId/image`.
- Store the returned `image_key` and set status to `SYNCED`.

Pull flow:
- When a record has `image_key` and no cached local file,
  download the file using the `download_url` returned by the API.
- Save it locally and update `image_path`.

## UI Access Pattern
Expose data through repositories:
- `getFarmsForUser(userId)`
- `getCowsByFarm(farmId)`
- `getRecordsByCow(cowId)`

This keeps UI logic clean and avoids direct API calls in widgets.

## Tests
See `app/README.tests.md` for running app tests (local DB + real API sync).
