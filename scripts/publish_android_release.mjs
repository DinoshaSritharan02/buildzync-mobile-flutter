import { execFileSync } from 'node:child_process';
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

function encodeRfc3986(value) {
  return encodeURIComponent(value).replace(/[!'()*]/g, (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`);
}

function buildCanonicalQueryString(queryParams) {
  const entries = Object.entries(queryParams || {});
  if (entries.length === 0) return '';
  return entries
    .map(([k, v]) => [encodeRfc3986(k), encodeRfc3986(v ?? '')])
    .sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : a[1] < b[1] ? -1 : a[1] > b[1] ? 1 : 0))
    .map(([k, v]) => `${k}=${v}`)
    .join('&');
}

function s3RequestOnce(cfg, { method, objectKey, queryParams = {}, bodyBuffer = Buffer.alloc(0), contentType = null }) {
  const host = `${cfg.accountId}.r2.cloudflarestorage.com`;
  const region = 'auto';
  const service = 's3';
  const now = new Date();
  const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
  const dateStamp = amzDate.slice(0, 8);
  const payloadHash = sha256Hex(bodyBuffer);
  const canonicalUri = `/${cfg.bucketName}/${objectKey.split('/').map(encodeRfc3986).join('/')}`;
  const canonicalQueryString = buildCanonicalQueryString(queryParams);
  const requestPath = canonicalQueryString ? `${canonicalUri}?${canonicalQueryString}` : canonicalUri;

  const signHeaders = {
    'content-length': String(bodyBuffer.length),
    host,
    'x-amz-content-sha256': payloadHash,
    'x-amz-date': amzDate,
  };
  if (contentType) {
    signHeaders['content-type'] = contentType;
  }

  const sortedKeys = Object.keys(signHeaders).sort();
  const canonicalHeaders = sortedKeys.map((k) => `${k}:${signHeaders[k].trim()}\n`).join('');
  const signedHeaders = sortedKeys.join(';');

  const canonicalRequest = [
    method,
    canonicalUri,
    canonicalQueryString,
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

  const reqHeaders = {
    'content-length': bodyBuffer.length,
    'x-amz-content-sha256': payloadHash,
    'x-amz-date': amzDate,
    authorization: authHeader,
  };
  if (contentType) {
    reqHeaders['content-type'] = contentType;
  }

  const tmpDir = 'H:\\dev-tools\\temp';
  fs.mkdirSync(tmpDir, { recursive: true });
  const partFile = path.join(tmpDir, `r2-part-${process.pid}.bin`);
  const hdrFile = path.join(tmpDir, `r2-hdr-${process.pid}.txt`);
  const bodyFile = path.join(tmpDir, `r2-body-${process.pid}.txt`);

  const headerArgs = [];
  for (const [k, v] of Object.entries(reqHeaders)) {
    headerArgs.push('-H', `${k}: ${v}`);
  }
  headerArgs.push('-H', 'Expect:');

  const url = `https://${host}${requestPath}`;
  try {
    if (bodyBuffer.length > 0) {
      fs.writeFileSync(partFile, bodyBuffer);
    }

    const args = [
      '-4',
      '--http1.1',
      '-sS',
      '--connect-timeout',
      '20',
      '--max-time',
      '120',
      '-X',
      method,
      '-D',
      hdrFile,
      '-o',
      bodyFile,
      ...headerArgs,
      ...(bodyBuffer.length > 0 ? ['--data-binary', `@${partFile}`] : []),
      url,
    ];

    execFileSync('curl.exe', args, { stdio: ['ignore', 'pipe', 'pipe'] });

    const hdrText = fs.existsSync(hdrFile) ? fs.readFileSync(hdrFile, 'utf8') : '';
    const statusMatches = [...hdrText.matchAll(/^HTTP\/\S+\s+(\d{3})/gm)];
    const status = statusMatches.length > 0 ? Number.parseInt(statusMatches[statusMatches.length - 1][1], 10) : 0;
    const etagMatch = hdrText.match(/^etag:\s*(.+)$/im);
    const etag = etagMatch ? etagMatch[1].trim() : '';
    const text = fs.existsSync(bodyFile) ? fs.readFileSync(bodyFile, 'utf8') : '';
    return { status, headers: { etag }, text };
  } finally {
    for (const f of [partFile, hdrFile, bodyFile]) {
      try {
        if (fs.existsSync(f)) fs.unlinkSync(f);
      } catch {}
    }
  }
}

async function s3RequestWithRetry(cfg, params) {
  const maxAttempts = 4;
  let lastError;
  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      const res = await s3RequestOnce(cfg, params);
      if (res.status >= 200 && res.status < 300) {
        return res;
      }
      const err = new Error(`R2 ${params.method} ${params.objectKey} failed: HTTP ${res.status} — ${res.text}`);
      if (res.status < 500 || attempt === maxAttempts) {
        throw err;
      }
      lastError = err;
      console.warn(`  Attempt ${attempt}/${maxAttempts} got HTTP ${res.status}; retrying in 3s...`);
    } catch (err) {
      lastError = err;
      if (err.message.includes('HTTP 4') || attempt === maxAttempts) {
        throw err;
      }
      console.warn(`  Attempt ${attempt}/${maxAttempts} failed (${err.message}); retrying in 3s...`);
    }
    await new Promise((r) => setTimeout(r, 3000));
  }
  throw lastError;
}

async function putR2Object(cfg, objectKey, bodyBuffer, contentType) {
  const multipartThreshold = 6 * 1024 * 1024;
  if (bodyBuffer.length <= multipartThreshold) {
    const res = await s3RequestWithRetry(cfg, {
      method: 'PUT',
      objectKey,
      bodyBuffer,
      contentType,
    });
    return res.status;
  }

  const partSize = 5 * 1024 * 1024;
  const totalParts = Math.ceil(bodyBuffer.length / partSize);

  const initRes = await s3RequestWithRetry(cfg, {
    method: 'POST',
    objectKey,
    queryParams: { uploads: '' },
    contentType,
  });
  const uploadIdMatch = initRes.text.match(/<UploadId>([^<]+)<\/UploadId>/);
  if (!uploadIdMatch) {
    throw new Error(`Could not parse UploadId from R2 response: ${initRes.text}`);
  }
  const uploadId = uploadIdMatch[1].trim();

  const completedParts = [];
  for (let partNumber = 1; partNumber <= totalParts; partNumber++) {
    const start = (partNumber - 1) * partSize;
    const end = Math.min(start + partSize, bodyBuffer.length);
    const slice = bodyBuffer.subarray(start, end);
    const partRes = await s3RequestWithRetry(cfg, {
      method: 'PUT',
      objectKey,
      queryParams: { partNumber: String(partNumber), uploadId },
      bodyBuffer: slice,
      contentType: 'application/octet-stream',
    });
    const rawEtag = String(partRes.headers.etag || '').replaceAll('"', '').trim();
    if (!rawEtag) {
      throw new Error(`Missing ETag header on R2 part ${partNumber}`);
    }
    completedParts.push({ partNumber, etag: rawEtag });
    console.log(`    part ${partNumber}/${totalParts} (${(slice.length / (1024 * 1024)).toFixed(2)} MB) -> HTTP ${partRes.status}`);
  }

  const completeXml = [
    '<CompleteMultipartUpload>',
    ...completedParts.map((p) => `<Part><PartNumber>${p.partNumber}</PartNumber><ETag>"${p.etag}"</ETag></Part>`),
    '</CompleteMultipartUpload>',
  ].join('');

  const completeRes = await s3RequestWithRetry(cfg, {
    method: 'POST',
    objectKey,
    queryParams: { uploadId },
    bodyBuffer: Buffer.from(completeXml, 'utf8'),
    contentType: 'application/xml',
  });
  return completeRes.status;
}

const projectRoot = process.cwd();
const pubspecPath = path.join(projectRoot, 'pubspec.yaml');
const apkDir = path.join(projectRoot, 'build', 'app', 'outputs', 'flutter-apk');
const universalApkPath = path.join(apkDir, 'app-release.apk');

const releaseNotes = process.argv[2] && !process.argv[2].startsWith('--')
  ? process.argv[2]
  : 'Bug fixes, live sync enhancements, and performance improvements.';
const mandatory = process.argv.includes('--mandatory');
const manifestOnly = process.argv.includes('--manifest-only');

const pubspec = fs.readFileSync(pubspecPath, 'utf8');
const match = pubspec.match(/^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)/m);
if (!match) {
  throw new Error('Could not parse version: X.Y.Z+N from pubspec.yaml');
}

const versionName = match[1];
const versionCode = Number.parseInt(match[2], 10);

// Flutter --split-per-abi adds 1000 * ABI_VERSION to the APK's Android versionCode.
const abiVersionOffsets = {
  'armeabi-v7a': 1000,
  'arm64-v8a': 2000,
  x86_64: 4000,
};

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
  const splitVersionCode = (abiVersionOffsets[entry.abi] || 0) + versionCode;
  if (!manifestOnly) {
    console.log(
      `Uploading ${fileName} (${(buf.length / (1024 * 1024)).toFixed(2)} MB) to R2 bucket ${cfg.bucketName}...`,
    );
    const status = await putR2Object(cfg, objectKey, buf, 'application/vnd.android.package-archive');
    console.log(`  [${entry.abi}] uploaded -> HTTP ${status}`);
  } else {
    console.log(`  [${entry.abi}] manifest-only -> ${fileName} (versionCode ${splitVersionCode})`);
  }
  abisManifest[entry.abi] = {
    versionCode: splitVersionCode,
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
  if (!manifestOnly) {
    console.log(
      `Uploading ${apkFileName} (${(apkBuffer.length / (1024 * 1024)).toFixed(2)} MB) to R2 bucket ${cfg.bucketName}...`,
    );
    const apkStatus = await putR2Object(cfg, apkObjectKey, apkBuffer, 'application/vnd.android.package-archive');
    console.log(`APK uploaded -> HTTP ${apkStatus}`);
  }
  primaryArtifact = {
    versionCode,
    apkObjectKey,
    apkFileName,
    apkSizeBytes: apkBuffer.length,
    sha256,
  };
}

const topLevelVersionCode = primaryArtifact.versionCode ?? versionCode;
const manifestObjectKey = 'releases/android/latest.json';
const manifest = {
  versionCode: topLevelVersionCode,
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
  `Published Android release v${versionName} (build ${versionCode}, primary versionCode ${topLevelVersionCode}) — primary size ${(primaryArtifact.apkSizeBytes / (1024 * 1024)).toFixed(2)} MB!`,
);
