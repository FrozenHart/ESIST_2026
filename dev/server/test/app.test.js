const { test, before, after, beforeEach } = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const request = require("supertest");

const db = require("../src/db");

process.env.S3_BUCKET = process.env.S3_BUCKET || "percison-livestock-app";
process.env.S3_PRESIGN_EXPIRES = "60";
process.env.S3_ENDPOINT = "http://minio:9000";
process.env.S3_PUBLIC_ENDPOINT = "http://localhost:9000";

const app = require("../src/app");

const uuid = () => (crypto.randomUUID ? crypto.randomUUID() : `id-${Date.now()}-${Math.random()}`);

async function resetDb() {
  await db.query("DELETE FROM farm_access");
  await db.query("DELETE FROM biometric_record");
  await db.query("DELETE FROM cow");
  await db.query("DELETE FROM farm");
  await db.query("DELETE FROM users");

  await db.query("INSERT INTO users (uid, name, email, role) VALUES ($1,$2,$3,$4)", ["user-001", "Ana", "ana@example.com", "criador"]);
  await db.query("INSERT INTO users (uid, name, email, role) VALUES ($1,$2,$3,$4)", ["tech-001", "Eva", "eva@example.com", "tecnico"]);
  await db.query(
    "INSERT INTO farm (farm_uuid, ownerUid, farm_name, location, access_code, access_code_expires_at) VALUES ($1,$2,$3,$4,$5, CURRENT_TIMESTAMP + interval '7 days')",
    ["farm-001", "user-001", "Green Valley", "North", "GV-ACCESS-001"]
  );
  await db.query("INSERT INTO cow (cow_uuid, farm_uuid, breed, date_registered) VALUES ($1,$2,$3,CURRENT_DATE)", ["cow-001", "farm-001", "Holstein"]);
}

before(async () => {
  await resetDb();
});

beforeEach(async () => {
  await resetDb();
});

after(async () => {
  await db.pool.end();
});

test("GET /health", async () => {
  const res = await request(app).get("/health");
  assert.equal(res.statusCode, 200);
  assert.deepEqual(res.body, { status: "ok" });
});

test("POST /farm/:farmUuid/access-code rotates code", async () => {
  const res = await request(app)
    .post("/farm/farm-001/access-code")
    .send({ expires_in_days: 5 });

  assert.equal(res.statusCode, 200);
  assert.equal(res.body.farm_uuid, "farm-001");
  assert.ok(res.body.access_code);
});

test("POST /farm/access redeems code", async () => {
  const res = await request(app)
    .post("/farm/access")
    .send({ access_code: "GV-ACCESS-001", tecnico_uid: "tech-001" });

  assert.equal(res.statusCode, 201);
  assert.equal(res.body.farm_uuid, "farm-001");
});

test("GET /farm/tecnico/:tecnicoUid lists farms", async () => {
  await request(app)
    .post("/farm/access")
    .send({ access_code: "GV-ACCESS-001", tecnico_uid: "tech-001" });

  const res = await request(app).get("/farm/tecnico/tech-001");
  assert.equal(res.statusCode, 200);
  assert.equal(res.body.farms.length, 1);
  assert.equal(res.body.farms[0].farm_uuid, "farm-001");
});

test("POST /records creates a record", async () => {
  const res = await request(app)
    .post("/records")
    .send({
      cow_uuid: "cow-001",
      measure_a1: 1,
      measure_a2: 2,
      measure_a3: 3,
      measure_a4: 4,
      measure_b1: 5,
      measure_b2: 6,
    });

  assert.equal(res.statusCode, 201);
  assert.ok(res.body.record_uuid);
});

test("POST /records/:recordId/image uploads and returns URL", async () => {
  const createRes = await request(app)
    .post("/records")
    .send({
      cow_uuid: "cow-001",
      measure_a1: 1,
      measure_a2: 2,
      measure_a3: 3,
      measure_a4: 4,
      measure_b1: 5,
      measure_b2: 6,
    });

  const recordId = createRes.body.record_uuid;

  const uploadRes = await request(app)
    .post(`/records/${recordId}/image`)
    .attach("file", Buffer.from("test-image"), "test.jpg");

  assert.equal(uploadRes.statusCode, 200);
  assert.ok(uploadRes.body.image_key);
  assert.ok(uploadRes.body.download_url);
});

test("GET /records/:recordId returns record with download_url", async () => {
  const createRes = await request(app)
    .post("/records")
    .send({
      cow_uuid: "cow-001",
      measure_a1: 1,
      measure_a2: 2,
      measure_a3: 3,
      measure_a4: 4,
      measure_b1: 5,
      measure_b2: 6,
    });

  const recordId = createRes.body.record_uuid;

  await request(app)
    .post(`/records/${recordId}/image`)
    .attach("file", Buffer.from("test-image"), "test.jpg");

  const res = await request(app).get(`/records/${recordId}`);
  assert.equal(res.statusCode, 200);
  assert.equal(res.body.record_uuid, recordId);
  assert.ok(res.body.download_url);
});

test("POST /sync/push inserts records", async () => {
  const id = uuid();
  const res = await request(app)
    .post("/sync/push")
    .send({
      records: [
        {
          record_uuid: id,
          cow_uuid: "cow-001",
          measure_a1: 1,
          measure_a2: 1,
          measure_a3: 1,
          measure_a4: 1,
          measure_b1: 1,
          measure_b2: 1,
          client_updated_at: new Date().toISOString(),
        },
      ],
    });

  assert.equal(res.statusCode, 200);
  assert.equal(res.body.results[0].status, "inserted");
});

test("GET /sync/pull returns datasets", async () => {
  const res = await request(app).get("/sync/pull?datasets=users,farms,cows,records&limit=10");
  assert.equal(res.statusCode, 200);
  assert.ok(Array.isArray(res.body.users));
  assert.ok(Array.isArray(res.body.farms));
  assert.ok(Array.isArray(res.body.cows));
  assert.ok(Array.isArray(res.body.records));
});
