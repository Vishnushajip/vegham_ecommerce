import { onRequest } from 'firebase-functions/v2/https';
import { defineSecret } from 'firebase-functions/params';
import type { Express } from 'express';

const encryptionPrivateKey = defineSecret('API_ENCRYPTION_PRIVATE_KEY');

let cachedAppPromise: Promise<Express> | null = null;

async function getApp(): Promise<Express> {
  if (!cachedAppPromise) {
    cachedAppPromise = (async () => {
      await import('reflect-metadata');
      const { createConfiguredExpressApp } = await import('./bootstrap');
      return createConfiguredExpressApp();
    })();
  }
  return cachedAppPromise;
}

export const api = onRequest(
  {
    region: 'asia-south1',
    memory: '512MiB',
    timeoutSeconds: 60,
    maxInstances: 10,
    cors: false,
    secrets: [encryptionPrivateKey],
  },
  async (req, res) => {
    process.env.API_ENCRYPTION_PRIVATE_KEY = encryptionPrivateKey.value();
    const app = await getApp();
    app(req, res);
  },
);
