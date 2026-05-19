const express = require("express");
const multer = require("multer");
const crypto = require("crypto");
const db = require("./db");
const { uploadObject, getDownloadUrl } = require("./s3");

const app = express();
const port = Number(process.env.SERVER_PORT || 3000);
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

app.listen(port, () => {
  console.log(`ESIST API listening on ${port}`);
});
