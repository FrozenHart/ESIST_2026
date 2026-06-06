const fs = require("fs");
const path = require("path");

const apiBase = process.env.API_BASE || "http://127.0.0.1:3000";
const imagePath = process.env.IMAGE_PATH || path.join(__dirname, "sample.jpg");

async function main() {
  if (!fs.existsSync(imagePath)) {
    throw new Error(`Image not found: ${imagePath}`);
  }

  const recordRes = await fetch(`${apiBase}/records`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      cow_uuid: process.env.COW_UUID || "cow-001",
      measure_a1: 1,
      measure_a2: 2,
      measure_a3: 3,
      measure_a4: 4,
      measure_b1: 5,
      measure_b2: 6,
    }),
  });

  if (!recordRes.ok) {
    throw new Error(`Create record failed: ${recordRes.status}`);
  }

  const recordData = await recordRes.json();
  const recordId = recordData.record_uuid;

  const form = new FormData();
  const buffer = fs.readFileSync(imagePath);
  const filename = path.basename(imagePath);
  const file = new File([buffer], filename, { type: "image/jpeg" });
  form.append("file", file);

  const uploadRes = await fetch(`${apiBase}/records/${recordId}/image`, {
    method: "POST",
    body: form,
  });

  if (!uploadRes.ok) {
    throw new Error(`Upload failed: ${uploadRes.status}`);
  }

  const uploadData = await uploadRes.json();

  const fetchRes = await fetch(`${apiBase}/records/${recordId}`);
  const fetchData = await fetchRes.json();

  console.log({ recordId, upload: uploadData, record: fetchData });
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
