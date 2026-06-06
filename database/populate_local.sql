PRAGMA foreign_keys = ON;

INSERT INTO users (uid, name, email, role)
VALUES
  ('user-001', 'Ana Silva', 'ana.silva@example.com', 'criador'),
  ('user-002', 'Rui Costa', 'rui.costa@example.com', 'criador'),
  ('tech-001', 'Eva Santos', 'eva.santos@example.com', 'tecnico');

INSERT INTO farm (farm_uuid, ownerUid, farm_name, location, access_code, access_code_expires_at)
VALUES
  ('farm-001', 'user-001', 'Green Valley', 'North Ridge', 'GV-ACCESS-001', datetime('now', '+30 days')),
  ('farm-002', 'user-002', 'Sunnybrook', 'East Plain', 'SB-ACCESS-002', datetime('now', '+30 days'));

INSERT INTO farm_access (farm_uuid, tecnico_uid)
VALUES
  ('farm-001', 'tech-001');

INSERT INTO cow (cow_uuid, farm_uuid, breed, date_registered)
VALUES
  ('cow-001', 'farm-001', 'Holstein', date('now')),
  ('cow-002', 'farm-001', 'Jersey', date('now')),
  ('cow-003', 'farm-002', 'Angus', date('now'));

INSERT INTO biometric_record (
  record_uuid,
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
  image_path,
  capture_timestamp,
  sync_status
)
VALUES
  ('rec-001', 'cow-001', 10.5, 12.1, 9.8, 11.0, 7.2, 8.3, 1.2, 450.0, 320.0, '/data/user/0/app.cache/records/rec-001.jpg', datetime('now'), 'PENDING'),
  ('rec-002', 'cow-001', 10.8, 12.4, 9.9, 11.2, 7.1, 8.0, NULL, 452.0, 321.0, '/data/user/0/app.cache/records/rec-002.jpg', datetime('now'), 'SYNCED'),
  ('rec-003', 'cow-002', 9.7, 11.9, 9.5, 10.7, 6.8, 7.9, 1.1, 430.0, 310.0, '/data/user/0/app.cache/records/rec-003.jpg', datetime('now'), 'PENDING'),
  ('rec-004', 'cow-003', 11.2, 13.0, 10.4, 11.8, 7.5, 8.7, 1.3, 470.0, 335.0, '/data/user/0/app.cache/records/rec-004.jpg', datetime('now'), 'PENDING');
