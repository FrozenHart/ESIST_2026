const { S3Client, PutObjectCommand, GetObjectCommand } = require("@aws-sdk/client-s3");
const { getSignedUrl } = require("@aws-sdk/s3-request-presigner");

const endpoint = process.env.S3_ENDPOINT;
const accessKeyId = process.env.S3_ACCESS_KEY;
const secretAccessKey = process.env.S3_SECRET_KEY;

const s3 = new S3Client({
  region: "us-east-1",
  endpoint,
  forcePathStyle: true,
  credentials: {
    accessKeyId,
    secretAccessKey,
  },
});

const bucket = process.env.S3_BUCKET;
const publicEndpoint = process.env.S3_PUBLIC_ENDPOINT || endpoint;
const presignExpires = Number(process.env.S3_PRESIGN_EXPIRES || 900);

async function uploadObject(key, buffer, contentType) {
  const command = new PutObjectCommand({
    Bucket: bucket,
    Key: key,
    Body: buffer,
    ContentType: contentType,
  });

  await s3.send(command);
  return key;
}

async function getDownloadUrl(key) {
  if (!key) return null;

  const command = new GetObjectCommand({
    Bucket: bucket,
    Key: key,
  });

  const url = await getSignedUrl(s3, command, { expiresIn: presignExpires });

  if (!publicEndpoint || publicEndpoint === endpoint) {
    return url;
  }

  try {
    const signed = new URL(url);
    const base = new URL(publicEndpoint);
    signed.protocol = base.protocol;
    signed.host = base.host;
    return signed.toString();
  } catch (err) {
    return url;
  }
}

module.exports = {
  uploadObject,
  getDownloadUrl,
  bucket,
};
