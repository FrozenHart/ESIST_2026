CREATE TABLE users (
  uid TEXT PRIMARY KEY,
  name TEXT,
  email TEXT NOT NULL UNIQUE,
  role TEXT NOT NULL DEFAULT 'criador',
  create_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CHECK (create_at <= CURRENT_TIMESTAMP),
  CHECK (role IN ('criador', 'tecnico'))
);

CREATE TABLE farm (
  farm_uuid TEXT PRIMARY KEY,
  ownerUid TEXT NOT NULL,
  farm_name TEXT NOT NULL,
  location TEXT,
  access_code TEXT UNIQUE,
  access_code_expires_at TIMESTAMP,
  FOREIGN KEY (ownerUid) REFERENCES users(uid) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE farm_access (
  farm_uuid TEXT NOT NULL,
  tecnico_uid TEXT NOT NULL,
  granted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (farm_uuid, tecnico_uid),
  FOREIGN KEY (farm_uuid) REFERENCES farm(farm_uuid) ON DELETE CASCADE ON UPDATE CASCADE,
  FOREIGN KEY (tecnico_uid) REFERENCES users(uid) ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE cow (
  cow_uuid TEXT PRIMARY KEY,
  farm_uuid TEXT NOT NULL,
  breed TEXT,
  date_registered TIMESTAMP,
  FOREIGN KEY (farm_uuid) REFERENCES farm(farm_uuid) ON DELETE CASCADE ON UPDATE CASCADE,
  CHECK (date_registered IS NULL OR date_registered <= CURRENT_DATE)
);

CREATE TABLE biometric_record (
  record_uuid TEXT PRIMARY KEY,
  cow_uuid TEXT NOT NULL,
  measure_a1 NUMERIC NOT NULL,
  measure_a2 NUMERIC NOT NULL,
  measure_a3 NUMERIC NOT NULL,
  measure_a4 NUMERIC NOT NULL,
  measure_b1 NUMERIC NOT NULL,
  measure_b2 NUMERIC NOT NULL,
  measure_ANC NUMERIC,
  estimated_weight NUMERIC,
  estimated_volume NUMERIC,
  image_key TEXT,
  capture_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (cow_uuid) REFERENCES cow(cow_uuid) ON DELETE CASCADE ON UPDATE CASCADE,
  CHECK (capture_timestamp <= CURRENT_TIMESTAMP),
  CHECK (measure_a1 > 0 AND measure_a2 > 0),
  CHECK (measure_ANC IS NULL OR measure_ANC > 0),
  CHECK (estimated_weight IS NULL OR estimated_weight > 0),
  CHECK (estimated_volume IS NULL OR estimated_volume > 0)
);

CREATE INDEX idx_farm_owner_uid ON farm(ownerUid);
CREATE INDEX idx_farm_access_tecnico_uid ON farm_access(tecnico_uid);
CREATE INDEX idx_cow_farm_uuid ON cow(farm_uuid);
CREATE INDEX idx_biometric_record_cow_uuid ON biometric_record(cow_uuid);
