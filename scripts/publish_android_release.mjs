import crypto from 'node:crypto';
import dns from 'node:dns';
import fs from 'node:fs';
import path from 'node:path';

dns.setDefaultResultOrder('ipv4first');

function loadR2Config() {
  const envMap = { ...process.env };
  const envFile = process.env.R2_ENV_FILE || 'H:\\dev-tools\\render-buildzync-api.env';
  if (fs.existsSync(envFile)) {
    const raw = fs.readFileSync(envFile, 'utf8');
    for (const line of raw.split(/\r?\n/)) {
      const m = line.match(/^([^#=]+)=(.*)$/);
      if (m) {
        const k = m[1].trim();
        const v = m[2].trim();
        if (!envMap[k]) envMap[k] = v;
      }
    }
  }

  const accountId = envMap.R2_ACCOUNT_ID || envMap.BuildZync__Storage__R2__AccountId;
  const bucketName = envMap.R2_BUCKET_NAME || envMap.BuildZync__Storage__R2__BucketName || 'buildzync-files-dev';
  const accessKeyId = envMap.R2_ACCESS_KEY_ID || envMap.BuildZync__Storage__R2__AccessKeyId;
  const secretAccessKey = envMap.R2_SECRET_ACCESS_KEY || envMap.BuildZync__Storage__R2__SecretAccessKey;

  if (!accountId || !bucketName || !accessKeyId || !secretAccessKey) {
    throw new Error(
      'Missing Cloudflare R2 S3 credentials. Set R2_ACCOUNT_ID / R2_ACCESS_KEY_ID / R2_SECRET_ACCESS_KEY or R2_ENV_FILE.',
    );
  }

  return { accountId, bucketName, accessKeyId, secretAccessKey };
}

const sha256Hex = (data) => crypto.createHash('sha256').update(data).digest('hex');
const hmac = (key, data) => crypto.createHmac('sha256', key).update(data).digest();

async function putR2Object(cfg, objectKey, bodyBuffer, contentType) {
  const host = `${cfg.accountId}.r2.cloudflarestorage.com`;
  const region = 'auto';
  const service = 's3';
  const now = new Date();
  const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
  const dateStamp = amzDate.slice(0, 8);
  const payloadHash = sha256Hex(bodyBuffer);
  const canonicalUri = `/${cfg.bucketName}/${objectKey.split('/').map(encodeURIComponent).join('/')}`;

  const signHeaders = {
    'content-type': contentType,
    host,
    'x-amz-content-sha256': payloadHash,
    'x-amz-date': amzDate,
  };

  const sortedKeys = Object.keys(signHeaders).sort();
  const canonicalHeaders = sortedKeys.map((k) => `${k}:${signHeaders[k].trim()}\n`).join('');
  const signedHeaders = sortedKeys.join(';');

  const canonicalRequest = [
    'PUT',
    canonicalUri,
    '',
    canonicalHeaders,
    signedHeaders,
    payloadHash,
  ].join('\n');

  const credentialScope = `${dateStamp}/${region}/${service}/aws4_request`;
  const stringToSign = [
    'AWS4-HMAC-SHA256',
    amzDate,
    credentialScope,
    sha256Hex(canonicalRequest),
  ].join('\n');

  const kDate = hmac(`AWS4${cfg.secretAccessKey}`, dateStamp);
  const kRegion = hmac(kDate, region);
  const kService = hmac(kRegion, service);
  const kSigning = hmac(kService, 'aws4_request');
  const signature = crypto.createHmac('sha256', kSigning).update(stringToSign).digest('hex');

  const authHeader = `AWS4-HMAC-SHA256 Credential=${cfg.accessKeyId}/${credentialScope}, SignedHeaders=${signedHeaders}, Signature=${signature}`;

  const url = `https://${host}${canonicalUri}`;
  const res = await fetch(url, {
    method: 'PUT',
    headers: {
      'content-type': contentType,
      'x-amz-content-sha256': payloadHash,
      'x-amz-date': amzDate,
      authorization: authHeader,
    },
    body: bodyBuffer,
  });

  const text = await res.text();
  if (!res.ok) {
    throw new Error(`R2 PUT ${objectKey} failed: HTTP ${res.status} — ${text}`);
  }
  return res.status;
}

const projectRoot = process.cwd();
const pubspecPath = path.join(projectRoot, 'pubspec.yaml');
const apkDir = path.join(projectRoot, 'build', 'app', 'outputs', 'flutter-apk');
const universalApkPath = path.join(apkDir, 'app-release.apk');

const releaseNotes = process.argv[2] || 'Bug fixes, live sync enhancements, and performance improvements.';
const mandatory = process.argv.includes('--mandatory');

const pubspec = fs.readFileSync(pubspecPath, 'utf8');
const match = pubspec.match(/^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)/m);
if (!match) {
  throw new Error('Could not parse version: X.Y.Z+N from pubspec.yaml');
}

const versionName = match[1];
const versionCode = Number.parseInt(match[2], 10);

const supportedAbis = ['arm64-v8a', 'armeabi-v7a', 'x86_64'];
const foundSplitAbis = supportedAbis
  .map((abi) => ({ abi, filePath: path.join(apkDir, `app-${abi}-release.apk`) }))
  .filter((entry) => fs.existsSync(entry.filePath));

if (foundSplitAbis.length === 0 && !fs.existsSync(universalApkPath)) {
  throw new Error(
    `No release APK found in ${apkDir}. Run flutter build apk --release --split-per-abi first.`,
  );
}

const cfg = loadR2Config();
const abisManifest = {};

for (const entry of foundSplitAbis) {
  const buf = fs.readFileSync(entry.filePath);
  const sha = sha256Hex(buf);
  const fileName = `buildzync-owner-v${versionName}-b${versionCode}-${entry.abi}.apk`;
  const objectKey = `releases/android/${fileName}`;
  console.log(
    `Uploading ${fileName} (${(buf.length / (1024 * 1024)).toFixed(2)} MB) to R2 bucket ${cfg.bucketName}...`,
  );
  const status = await putR2Object(cfg, objectKey, buf, 'application/vnd.android.package-archive');
  console.log(`  [${entry.abi}] uploaded -> HTTP ${status}`);
  abisManifest[entry.abi] = {
    apkObjectKey: objectKey,
    apkFileName: fileName,
    apkSizeBytes: buf.length,
    sha256: sha,
  };
}

let primaryArtifact = abisManifest['arm64-v8a'] || Object.values(abisManifest)[0];
if (!primaryArtifact && fs.existsSync(universalApkPath)) {
  const apkBuffer = fs.readFileSync(universalApkPath);
  const sha256 = sha256Hex(apkBuffer);
  const apkFileName = `buildzync-owner-v${versionName}-b${versionCode}.apk`;
  const apkObjectKey = `releases/android/${apkFileName}`;
  console.log(
    `Uploading ${apkFileName} (${(apkBuffer.length / (1024 * 1024)).toFixed(2)} MB) to R2 bucket ${cfg.bucketName}...`,
  );
  const apkStatus = await putR2Object(cfg, apkObjectKey, apkBuffer, 'application/vnd.android.package-archive');
  console.log(`APK uploaded -> HTTP ${apkStatus}`);
  primaryArtifact = {
    apkObjectKey,
    apkFileName,
    apkSizeBytes: apkBuffer.length,
    sha256,
  };
}

const manifestObjectKey = 'releases/android/latest.json';
const manifest = {
  versionCode,
  versionName,
  apkObjectKey: primaryArtifact.apkObjectKey,
  apkFileName: primaryArtifact.apkFileName,
  apkSizeBytes: primaryArtifact.apkSizeBytes,
  sha256: primaryArtifact.sha256,
  releaseNotes,
  mandatory,
  publishedAtUtc: new Date().toISOString(),
  ...(Object.keys(abisManifest).length > 0 ? { abis: abisManifest } : {}),
};

console.log(`Updating manifest ${cfg.bucketName}/${manifestObjectKey}...`);
const manifestBuffer = Buffer.from(JSON.stringify(manifest, null, 2), 'utf8');
const manifestStatus = await putR2Object(cfg, manifestObjectKey, manifestBuffer, 'application/json');
console.log(`Manifest updated -> HTTP ${manifestStatus}`);

console.log(
  `Published Android release v${versionName} (build ${versionCode}) — primary size ${(primaryArtifact.apkSizeBytes / (1024 * 1024)).toFixed(2)} MB!`,
);
