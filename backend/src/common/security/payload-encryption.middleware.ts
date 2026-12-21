import { NextFunction, Request, Response } from 'express';
import {
  decryptText,
  deriveSessionKey,
  encryptText,
  isEnvelope,
  ServerKeyPair,
} from './payload-crypto';

export interface PayloadEncryptionOptions {
  serverKey: ServerKeyPair;
  enforce: boolean;
  maxSkewMs: number;
  exemptPrefixes: string[];
}

const REPLAY_WINDOW_MS = 5 * 60 * 1000;
const REPLAY_CACHE_LIMIT = 20000;

function reject(res: Response, status: number, errorCode: string, message: string): void {
  res.status(status).json({ success: false, message, errorCode, requestId: 'encryption' });
}

export function createPayloadEncryptionMiddleware(options: PayloadEncryptionOptions) {
  const seenNonces = new Map<string, number>();

  const rememberNonce = (nonce: string, now: number): boolean => {
    if (seenNonces.size > REPLAY_CACHE_LIMIT) {
      for (const [key, expiresAt] of seenNonces) {
        if (expiresAt < now) {
          seenNonces.delete(key);
        }
      }
      if (seenNonces.size > REPLAY_CACHE_LIMIT) {
        seenNonces.clear();
      }
    }
    if (seenNonces.has(nonce)) {
      return false;
    }
    seenNonces.set(nonce, now + REPLAY_WINDOW_MS);
    return true;
  };

  return (req: Request, res: Response, next: NextFunction): void => {
    const urlPath = req.originalUrl.split('?')[0];
    if (req.method === 'OPTIONS' || options.exemptPrefixes.some((p) => urlPath.startsWith(p))) {
      next();
      return;
    }

    const clientKey = req.header('x-client-key');
    if (!clientKey) {
      if (options.enforce) {
        reject(res, 400, 'ENCRYPTION_REQUIRED', 'Encrypted transport is required.');
        return;
      }
      next();
      return;
    }

    if (req.header('x-key-id') !== options.serverKey.keyId) {
      reject(res, 409, 'KEY_ROTATED', 'Encryption key changed. Please retry.');
      return;
    }

    const timestampHeader = req.header('x-timestamp') ?? '';
    const timestamp = Number(timestampHeader);
    const now = Date.now();
    if (!Number.isFinite(timestamp) || Math.abs(now - timestamp) > options.maxSkewMs) {
      reject(res, 400, 'STALE_REQUEST', 'Request timestamp is outside the allowed window.');
      return;
    }

    let sessionKey: Buffer;
    try {
      sessionKey = deriveSessionKey(options.serverKey, clientKey);
    } catch {
      reject(res, 400, 'INVALID_CLIENT_KEY', 'Invalid client encryption key.');
      return;
    }

    const requestAad = `${req.method}|${urlPath}|${timestampHeader}|req`;
    try {
      const sealedToken = req.header('x-auth-token');
      if (sealedToken) {
        const [n, c] = sealedToken.split('.');
        const token = decryptText(sessionKey, { n, c }, `${timestampHeader}|auth`);
        req.headers.authorization = `Bearer ${token}`;
      }
      delete req.headers['x-auth-token'];

      const hasBody = req.method !== 'GET' && req.method !== 'HEAD' && req.method !== 'DELETE';
      if (hasBody) {
        if (!isEnvelope(req.body)) {
          reject(res, 400, 'INVALID_ENVELOPE', 'Encrypted payload is malformed.');
          return;
        }
        if (!rememberNonce(req.body.n, now)) {
          reject(res, 400, 'REPLAYED_REQUEST', 'Duplicate request detected.');
          return;
        }
        req.body = JSON.parse(decryptText(sessionKey, req.body, requestAad)) as unknown;
      }
    } catch {
      reject(res, 400, 'DECRYPTION_FAILED', 'Unable to decrypt the request.');
      return;
    }

    const originalJson = res.json.bind(res);
    res.json = (body?: unknown) => {
      const sealed = encryptText(
        sessionKey,
        JSON.stringify(body ?? null),
        `${timestampHeader}|res`,
      );
      res.setHeader('X-Encrypted', '1');
      res.setHeader('Cache-Control', 'no-store');
      return originalJson(sealed);
    };
    next();
  };
}
