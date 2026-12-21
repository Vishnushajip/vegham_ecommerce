import 'reflect-metadata';
import { onRequest } from 'firebase-functions/v2/https';
import type { Express } from 'express';
import { createConfiguredExpressApp } from './bootstrap';

let cachedAppPromise: Promise<Express> | null = null;

function getApp(): Promise<Express> {
  if (!cachedAppPromise) {
    cachedAppPromise = createConfiguredExpressApp();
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
  },
  async (req, res) => {
    const app = await getApp();
    app(req, res);
  },
);
