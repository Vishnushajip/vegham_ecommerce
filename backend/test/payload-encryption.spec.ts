import express from 'express';
import request from 'supertest';
import { generateKeyPairSync, hkdfSync, diffieHellman, createPublicKey } from 'crypto';
import {
  decryptText,
  deriveSessionKey,
  encryptText,
  generateServerPrivateKeyBase64Url,
  loadServerKeyPair,
} from '../src/common/security/payload-crypto';
import { createPayloadEncryptionMiddleware } from '../src/common/security/payload-encryption.middleware';

function buildClient(serverPublicRaw: Buffer) {
  const { privateKey, publicKey } = generateKeyPairSync('x25519');
  const clientPublicRaw = Buffer.from(
    (publicKey.export({ format: 'jwk' }) as { x: string }).x,
    'base64url',
  );
  const serverPublic = createPublicKey({
    key: { kty: 'OKP', crv: 'X25519', x: serverPublicRaw.toString('base64url') },
    format: 'jwk',
  });
  const shared = diffieHellman({ privateKey, publicKey: serverPublic });
  const key = Buffer.from(
    hkdfSync('sha256', shared, Buffer.concat([clientPublicRaw, serverPublicRaw]), Buffer.from('vegham-payload-v1'), 32),
  );
  return { key, clientKey: clientPublicRaw.toString('base64url') };
}

describe('payload crypto', () => {
  it('round-trips and rejects tampering or wrong AAD', () => {
    const server = loadServerKeyPair();
    const client = buildClient(server.publicKeyRaw);
    const serverKey = deriveSessionKey(server, client.clientKey);
    expect(serverKey.equals(client.key)).toBe(true);
    const sealed = encryptText(client.key, '{"a":1}', 'aad');
    expect(decryptText(serverKey, sealed, 'aad')).toBe('{"a":1}');
    expect(() => decryptText(serverKey, sealed, 'other')).toThrow();
    const tampered = { ...sealed, c: sealed.c.slice(0, -2) + 'AA' };
    expect(() => decryptText(serverKey, tampered, 'aad')).toThrow();
  });

  it('loads a stable key pair from a configured private key', () => {
    const configured = generateServerPrivateKeyBase64Url();
    const first = loadServerKeyPair(configured);
    const second = loadServerKeyPair(configured);
    expect(first.keyId).toBe(second.keyId);
    expect(first.publicKeyRaw.equals(second.publicKeyRaw)).toBe(true);
  });
});

describe('payload encryption middleware', () => {
  const server = loadServerKeyPair();
  const app = express();
  app.use(express.json());
  app.use(
    '/api/v1',
    createPayloadEncryptionMiddleware({
      serverKey: server,
      enforce: true,
      maxSkewMs: 300000,
      exemptPrefixes: ['/api/v1/health'],
    }),
  );
  app.post('/api/v1/echo', (req, res) => {
    res.json({ got: req.body, auth: req.headers.authorization ?? null });
  });
  app.get('/api/v1/health', (_req, res) => {
    res.json({ ok: true });
  });

  const seal = (client: ReturnType<typeof buildClient>, body: unknown, ts: string, token?: string) => {
    const req = request(app)
      .post('/api/v1/echo')
      .set('X-Client-Key', client.clientKey)
      .set('X-Key-Id', server.keyId)
      .set('X-Timestamp', ts);
    if (token) {
      const t = encryptText(client.key, token, `${ts}|auth`);
      req.set('X-Auth-Token', `${t.n}.${t.c}`);
    }
    return req.send(encryptText(client.key, JSON.stringify(body), `POST|/api/v1/echo|${ts}|req`));
  };

  it('rejects plaintext requests when enforced', async () => {
    const res = await request(app).post('/api/v1/echo').send({ a: 1 });
    expect(res.status).toBe(400);
    expect(res.body.errorCode).toBe('ENCRYPTION_REQUIRED');
  });

  it('decrypts request, token header and encrypts the response', async () => {
    const client = buildClient(server.publicKeyRaw);
    const ts = String(Date.now());
    const res = await seal(client, { hello: 'world' }, ts, 'jwt-token-value');
    expect(res.status).toBe(200);
    expect(res.headers['x-encrypted']).toBe('1');
    expect(res.text).not.toContain('hello');
    const plain = JSON.parse(decryptText(client.key, res.body, `${ts}|res`));
    expect(plain).toEqual({ got: { hello: 'world' }, auth: 'Bearer jwt-token-value' });
  });

  it('rejects stale timestamps and replayed envelopes', async () => {
    const client = buildClient(server.publicKeyRaw);
    const stale = await seal(client, { a: 1 }, String(Date.now() - 3_600_000));
    expect(stale.body.errorCode).toBe('STALE_REQUEST');

    const ts = String(Date.now());
    const envelope = encryptText(client.key, '{"a":1}', `POST|/api/v1/echo|${ts}|req`);
    const send = () =>
      request(app)
        .post('/api/v1/echo')
        .set('X-Client-Key', client.clientKey)
        .set('X-Key-Id', server.keyId)
        .set('X-Timestamp', ts)
        .send(envelope);
    expect((await send()).status).toBe(200);
    expect((await send()).body.errorCode).toBe('REPLAYED_REQUEST');
  });

  it('reports key rotation and leaves exempt routes plaintext', async () => {
    const client = buildClient(server.publicKeyRaw);
    const res = await request(app)
      .post('/api/v1/echo')
      .set('X-Client-Key', client.clientKey)
      .set('X-Key-Id', 'stale')
      .send({});
    expect(res.status).toBe(409);
    const health = await request(app).get('/api/v1/health');
    expect(health.body).toEqual({ ok: true });
  });
});
