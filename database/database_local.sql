PRAGMA foreign_keys = ON;

CREATE TABLE users (
  uid TEXT PRIMARY KEY,
  name TEXT,
  email TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL DEFAULT 'criador',
  CHECK (role IN ('criador', 'tecnico'))
);

CREATE TABLE farm (
  farm_uuid TEXT PRIMARY KEY,
  ownerUid TEXT NOT NULL,
  farm_name TEXT NOT NULL,
  location TEXT,
  access_code TEXT UNIQUE,
  access_code_expires_at TEXT,
  FOREIGN KEY (ownerUid) REFERENCES users(uid) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE farm_access (
  farm_uuid TEXT NOT NULL,
  tecnico_uid TEXT NOT NULL,
  granted_at TEXT NOT NULL DEFAULT (datetime('now')),
  PRIMARY KEY (farm_uuid, tecnico_uid),
  FOREIGN KEY (farm_uuid) REFERENCES farm(farm_uuid) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (tecnico_uid) REFERENCES users(uid) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE cow (
  cow_uuid TEXT PRIMARY KEY,
  farm_uuid TEXT NOT NULL,
  breed TEXT,
  date_registered TEXT,
  FOREIGN KEY (farm_uuid) REFERENCES farm(farm_uuid) ON DELETE CASCADE ON UPDATE CASCADE,
  CHECK (date_registered IS NULL OR date(date_registered) <= date('now'))
);

CREATE TABLE biometric_record (
  record_uuid TEXT PRIMARY KEY,
  cow_uuid TEXT NOT NULL,
  measure_a1 REAL NOT NULL,
  measure_a2 REAL NOT NULL,
  measure_a3 REAL NOT NULL,
  measure_a4 REAL NOT NULL,
  measure_b1 REAL NOT NULL,
  measure_b2 REAL NOT NULL,
  measure_ANC REAL,
  estimated_weight REAL,
  estimated_volume REAL,
  image_path TEXT,
  capture_timestamp TEXT NOT NULL DEFAULT (datetime('now')),
  sync_status TEXT NOT NULL DEFAULT 'PENDING',
  FOREIGN KEY (cow_uuid) REFERENCES cow(cow_uuid) ON DELETE CASCADE ON UPDATE CASCADE,
  CHECK (datetime(capture_timestamp) <= datetime('now')),
  CHECK (measure_a1 > 0 AND measure_a2 > 0),
  CHECK (measure_ANC IS NULL OR measure_ANC > 0),
  CHECK (estimated_weight IS NULL OR estimated_weight > 0),
  CHECK (estimated_volume IS NULL OR estimated_volume > 0),
  CHECK (sync_status IN ('PENDING', 'SYNCED'))
);

CREATE INDEX idx_cow_farm_uuid ON cow(farm_uuid);
CREATE INDEX idx_biometric_record_cow_uuid ON biometric_record(cow_uuid);
CREATE INDEX idx_farm_access_tecnico_uid ON farm_access(tecnico_uid);

CREATE TRIGGER trg_biometric_record_set_pending
AFTER UPDATE OF
  cow_uuid,
  measure_a1,
  measure_a2,
  measure_a3,
  measure_a4,
  measure_b1,
  measure_b2,
  measure_ANC,
  estimated_weight,
  estimated_volume,
  capture_timestamp
ON biometric_record
WHEN NEW.sync_status <> 'PENDING'
BEGIN
  UPDATE biometric_record
  SET sync_status = 'PENDING'
  WHERE record_uuid = NEW.record_uuid;
END;
