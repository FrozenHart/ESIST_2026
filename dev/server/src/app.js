const express = require("express");
const multer = require("multer");
const crypto = require("crypto");
const db = require("./db");
const { uploadObject, getDownloadUrl } = require("./s3");

const app = express();
const upload = multer({ storage: multer.memoryStorage() });

app.use(express.json());
app.use((req, res, next) => {
  const startedAt = Date.now();
  res.on("finish", () => {
    const duration = Date.now() - startedAt;
    console.log(`${req.method} ${req.originalUrl} ${res.statusCode} ${duration}ms`);
  });
  next();
});

app.get("/health", (req, res) => {
  res.json({ status: "ok" });
});

app.post("/farm/:farmUuid/access-code", async (req, res) => {
  try {
    const { farmUuid } = req.params;
    const { expires_in_days } = req.body || {};

    const days = Number(expires_in_days || 30);
    if (Number.isNaN(days) || days <= 0) {
      return res.status(400).json({ error: "Invalid expires_in_days" });
    }

    const code = `FARM-${crypto.randomUUID().slice(0, 8).toUpperCase()}`;

    const result = await db.query(
      `UPDATE farm
       SET access_code = $1,
           access_code_expires_at = CURRENT_TIMESTAMP + ($2 || ' days')::interval
       WHERE farm_uuid = $3
       RETURNING farm_uuid, access_code, access_code_expires_at`,
      [code, String(days), farmUuid]
    );

    if (result.rows.length === 0) {
      return res.status(404).json({ error: "Farm not found" });
    }

    return res.json(result.rows[0]);
  } catch (err) {
    console.error("Rotate access code failed", err);
    return res.status(500).json({ error: "Failed to rotate access code" });
  }
});

app.post("/farm/access", async (req, res) => {
  try {
    const { access_code, tecnico_uid } = req.body || {};

    if (!access_code || !tecnico_uid) {
      return res.status(400).json({ error: "Missing access_code or tecnico_uid" });
    }

    const farmResult = await db.query(
      `SELECT farm_uuid
       FROM farm
       WHERE access_code = $1
         AND (access_code_expires_at IS NULL OR access_code_expires_at >= CURRENT_TIMESTAMP)`,
      [access_code]
    );

    if (farmResult.rows.length === 0) {
      return res.status(404).json({ error: "Invalid or expired access code" });
    }

    const farmUuid = farmResult.rows[0].farm_uuid;

    await db.query(
      `INSERT INTO farm_access (farm_uuid, tecnico_uid)
       VALUES ($1, $2)
       ON CONFLICT (farm_uuid, tecnico_uid) DO NOTHING`,
      [farmUuid, tecnico_uid]
    );

    return res.status(201).json({ farm_uuid: farmUuid, tecnico_uid });
  } catch (err) {
    console.error("Redeem access code failed", err);
    return res.status(500).json({ error: "Failed to redeem access code" });
  }
});

app.get("/farm/tecnico/:tecnicoUid", async (req, res) => {
  try {
    const { tecnicoUid } = req.params;

    const result = await db.query(
      `SELECT f.*
       FROM farm_access fa
       JOIN farm f ON f.farm_uuid = fa.farm_uuid
       WHERE fa.tecnico_uid = $1
       ORDER BY f.farm_name ASC`,
      [tecnicoUid]
    );

    return res.json({ farms: result.rows });
  } catch (err) {
    console.error("Fetch tecnico farms failed", err);
    return res.status(500).json({ error: "Failed to fetch farms" });
  }
});

app.post("/records", async (req, res) => {
  try {
    const {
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
      capture_timestamp,
    } = req.body || {};

    if (!cow_uuid || measure_a1 == null || measure_a2 == null || measure_a3 == null || measure_a4 == null || measure_b1 == null || measure_b2 == null) {
      return res.status(400).json({ error: "Missing required fields" });
    }

    const id = record_uuid || crypto.randomUUID();

    await db.query(
      `INSERT INTO biometric_record (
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
        capture_timestamp
      ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,COALESCE($12, CURRENT_TIMESTAMP))`,
      [
        id,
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
        capture_timestamp,
      ]
    );

    return res.status(201).json({ record_uuid: id });
  } catch (err) {
    console.error("Create record failed", err);
    return res.status(500).json({ error: "Failed to create record" });
  }
});

app.post("/sync/push", async (req, res) => {
  try {
    const { users, farms, cows, records } = req.body || {};
    if (!Array.isArray(users) && !Array.isArray(farms) && !Array.isArray(cows) && !Array.isArray(records)) {
      return res.status(400).json({ error: "Missing records" });
    }

    const results = [];

    if (Array.isArray(users)) {
      for (const user of users) {
        const { uid, name, email, role } = user || {};
        if (!uid || !email) {
          results.push({ entity: "user", id: uid, status: "skipped", reason: "missing ids" });
          continue;
        }

        const existing = await db.query("SELECT uid FROM users WHERE uid = $1", [uid]);
        if (existing.rows.length === 0) {
          await db.query(
            "INSERT INTO users (uid, name, email, role) VALUES ($1,$2,$3,COALESCE($4,'criador'))",
            [uid, name || null, email, role || null]
          );
          results.push({ entity: "user", id: uid, status: "inserted" });
        } else {
          results.push({ entity: "user", id: uid, status: "exists" });
        }
      }
    }

    if (Array.isArray(farms)) {
      for (const farm of farms) {
        const { farm_uuid, ownerUid, farm_name, location, access_code, access_code_expires_at } = farm || {};
        if (!farm_uuid || !ownerUid || !farm_name) {
          results.push({ entity: "farm", id: farm_uuid, status: "skipped", reason: "missing ids" });
          continue;
        }

        const existing = await db.query("SELECT farm_uuid FROM farm WHERE farm_uuid = $1", [farm_uuid]);
        if (existing.rows.length === 0) {
          await db.query(
            `INSERT INTO farm (farm_uuid, ownerUid, farm_name, location, access_code, access_code_expires_at)
             VALUES ($1,$2,$3,$4,$5,$6)`,
            [farm_uuid, ownerUid, farm_name, location || null, access_code || null, access_code_expires_at || null]
          );
          results.push({ entity: "farm", id: farm_uuid, status: "inserted" });
        } else {
          results.push({ entity: "farm", id: farm_uuid, status: "exists" });
        }
      }
    }

    if (Array.isArray(cows)) {
      for (const cow of cows) {
        const { cow_uuid, farm_uuid, breed, date_registered } = cow || {};
        if (!cow_uuid || !farm_uuid) {
          results.push({ entity: "cow", id: cow_uuid, status: "skipped", reason: "missing ids" });
          continue;
        }

        const existing = await db.query("SELECT cow_uuid FROM cow WHERE cow_uuid = $1", [cow_uuid]);
        if (existing.rows.length === 0) {
          await db.query(
            "INSERT INTO cow (cow_uuid, farm_uuid, breed, date_registered) VALUES ($1,$2,$3,$4)",
            [cow_uuid, farm_uuid, breed || null, date_registered || null]
          );
          results.push({ entity: "cow", id: cow_uuid, status: "inserted" });
        } else {
          results.push({ entity: "cow", id: cow_uuid, status: "exists" });
        }
      }
    }

    if (Array.isArray(records)) {
      for (const record of records) {
        const {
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
          capture_timestamp,
          client_updated_at,
        } = record || {};

        if (!record_uuid || !cow_uuid) {
          results.push({ entity: "record", id: record_uuid, status: "skipped", reason: "missing ids" });
          continue;
        }

        const existing = await db.query(
          "SELECT record_uuid, capture_timestamp FROM biometric_record WHERE record_uuid = $1",
          [record_uuid]
        );

        if (existing.rows.length > 0) {
          if (client_updated_at) {
            const serverTimestamp = existing.rows[0].capture_timestamp;
            if (!serverTimestamp || new Date(client_updated_at) > new Date(serverTimestamp)) {
              await db.query(
                `UPDATE biometric_record
                 SET cow_uuid = $1,
                     measure_a1 = $2,
                     measure_a2 = $3,
                     measure_a3 = $4,
                     measure_a4 = $5,
                     measure_b1 = $6,
                     measure_b2 = $7,
                     measure_ANC = $8,
                     estimated_weight = $9,
                     estimated_volume = $10,
                     capture_timestamp = COALESCE($11, capture_timestamp)
                 WHERE record_uuid = $12`,
                [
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
                  capture_timestamp,
                  record_uuid,
                ]
              );
              results.push({ entity: "record", id: record_uuid, status: "updated" });
            } else {
              results.push({ entity: "record", id: record_uuid, status: "kept" });
            }
          } else {
            results.push({ entity: "record", id: record_uuid, status: "exists" });
          }
          continue;
        }

        await db.query(
          `INSERT INTO biometric_record (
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
            capture_timestamp
          ) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,COALESCE($12, CURRENT_TIMESTAMP))`,
          [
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
            capture_timestamp,
          ]
        );

        results.push({ entity: "record", id: record_uuid, status: "inserted" });
      }
    }

    return res.json({ results });
  } catch (err) {
    console.error("Sync push failed", err);
    return res.status(500).json({ error: "Failed to sync push" });
  }
});

app.get("/sync/pull", async (req, res) => {
  try {
    const since = req.query.since;
    const limit = Number(req.query.limit || 200);

    const datasets = req.query.datasets
      ? String(req.query.datasets).split(",").map((v) => v.trim().toLowerCase()).filter(Boolean)
      : ["users", "farms", "cows", "records"];

    const response = {};

    if (datasets.includes("users")) {
      const users = await db.query("SELECT * FROM users ORDER BY create_at ASC LIMIT $1", [limit]);
      response.users = users.rows;
    }

    if (datasets.includes("farms")) {
      const farms = await db.query("SELECT * FROM farm ORDER BY farm_name ASC LIMIT $1", [limit]);
      response.farms = farms.rows;
    }

    if (datasets.includes("cows")) {
      const cows = await db.query("SELECT * FROM cow ORDER BY cow_uuid ASC LIMIT $1", [limit]);
      response.cows = cows.rows;
    }

    if (datasets.includes("records")) {
      const params = [];
      let where = "";

      if (since) {
        params.push(since);
        where = "WHERE capture_timestamp >= $1";
      }

      const sql = `SELECT * FROM biometric_record ${where} ORDER BY capture_timestamp ASC LIMIT $${params.length + 1}`;
      params.push(limit);

      const result = await db.query(sql, params);
      response.records = result.rows;
    }

    return res.json(response);
  } catch (err) {
    console.error("Sync pull failed", err);
    return res.status(500).json({ error: "Failed to sync pull" });
  }
});

app.post("/records/:recordId/image", upload.single("file"), async (req, res) => {
  try {
    const recordId = req.params.recordId;
    const file = req.file;

    if (!file) {
      return res.status(400).json({ error: "Missing file" });
    }

    const ext = file.originalname.includes(".") ? file.originalname.split(".").pop() : "bin";
    const key = `biometric/${recordId}.${ext}`;

    await uploadObject(key, file.buffer, file.mimetype || "application/octet-stream");

    await db.query("UPDATE biometric_record SET image_key = $1 WHERE record_uuid = $2", [key, recordId]);

    const downloadUrl = await getDownloadUrl(key);
    return res.json({ image_key: key, download_url: downloadUrl });
  } catch (err) {
    console.error("Upload image failed", err);
    return res.status(500).json({ error: "Failed to upload image" });
  }
});

app.get("/records/:recordId", async (req, res) => {
  try {
    const recordId = req.params.recordId;
    const result = await db.query("SELECT * FROM biometric_record WHERE record_uuid = $1", [recordId]);

    if (result.rows.length === 0) {
      return res.status(404).json({ error: "Record not found" });
    }

    const record = result.rows[0];
    const downloadUrl = await getDownloadUrl(record.image_key);

    return res.json({
      ...record,
      download_url: downloadUrl,
    });
  } catch (err) {
    console.error("Fetch record failed", err);
    return res.status(500).json({ error: "Failed to fetch record" });
  }
});

app.use((err, req, res, next) => {
  console.error("Unhandled error", err);
  if (res.headersSent) {
    return next(err);
  }
  return res.status(500).json({ error: "Internal server error" });
});

process.on("unhandledRejection", (reason) => {
  console.error("Unhandled rejection", reason);
});

process.on("uncaughtException", (err) => {
  console.error("Uncaught exception", err);
});

module.exports = app;
