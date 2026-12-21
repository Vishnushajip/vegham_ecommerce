export const loadAppConfig = () => {
  const allowedOriginsRaw =
    process.env.ALLOWED_ORIGINS ??
    'https://vegham-904ee.web.app,https://vegham-904ee.firebaseapp.com,http://localhost:5000,http://localhost:5173,http://localhost:8080';

  return {
    nodeEnv: process.env.NODE_ENV ?? 'development',
    port: Number(process.env.PORT ?? 3000),
    firebaseProjectId: process.env.FIREBASE_PROJECT_ID ?? 'vegham-904ee',
    firebaseStorageBucket:
      process.env.FIREBASE_STORAGE_BUCKET ?? 'vegham-904ee.firebasestorage.app',
    allowedOrigins: allowedOriginsRaw
      .split(',')
      .map((origin) => origin.trim())
      .filter((origin) => origin.length > 0),
    rateLimitWindowMs: Number(process.env.RATE_LIMIT_WINDOW_MS ?? 60000),
    rateLimitMaxGlobal: Number(process.env.RATE_LIMIT_MAX_GLOBAL ?? 120),
    rateLimitMaxAuth: Number(process.env.RATE_LIMIT_MAX_AUTH ?? 30),
    rateLimitMaxWrite: Number(process.env.RATE_LIMIT_MAX_WRITE ?? 40),
    rateLimitMaxUpload: Number(process.env.RATE_LIMIT_MAX_UPLOAD ?? 20),
    trustProxy: Number(process.env.TRUST_PROXY ?? 1),
    maxJsonBody: process.env.MAX_JSON_BODY ?? '1mb',
    maxUploadBytes: Number(process.env.MAX_UPLOAD_BYTES ?? 5242880),
    apiVersion: process.env.API_VERSION ?? 'v1',
    encryptionPrivateKey: process.env.API_ENCRYPTION_PRIVATE_KEY,
    enforceEncryption: (process.env.ENFORCE_ENCRYPTION ?? 'true') !== 'false',
    maxRequestSkewMs: Number(process.env.MAX_REQUEST_SKEW_MS ?? 300000),
  };
};
