import {
  createCipheriv,
  createDecipheriv,
  createPrivateKey,
  createPublicKey,
  diffieHellman,
  generateKeyPairSync,
  hkdfSync,
  KeyObject,
  randomBytes,
} from 'crypto';

const PKCS8_X25519_PREFIX = Buffer.from('302e020100300506032b656e04220420', 'hex');
const NONCE_BYTES = 12;
const TAG_BYTES = 16;
const HKDF_INFO = Buffer.from('vegham-payload-v1', 'utf8');

export interface EncryptedEnvelope {
  n: string;
  c: string;
}

export interface ServerKeyPair {
  keyId: string;
  privateKey: KeyObject;
  publicKeyRaw: Buffer;
}

export function loadServerKeyPair(privateKeyBase64Url?: string): ServerKeyPair {
  let privateKey: KeyObject;
  if (privateKeyBase64Url) {
    const raw = Buffer.from(privateKeyBase64Url, 'base64url');
    if (raw.length !== 32) {
      throw new Error('API_ENCRYPTION_PRIVATE_KEY must be 32 bytes, base64url encoded.');
    }
    privateKey = createPrivateKey({
      key: Buffer.concat([PKCS8_X25519_PREFIX, raw]),
      format: 'der',
      type: 'pkcs8',
    });
  } else {
    privateKey = generateKeyPairSync('x25519').privateKey;
  }
  const jwk = createPublicKey(privateKey).export({ format: 'jwk' }) as { x: string };
  const publicKeyRaw = Buffer.from(jwk.x, 'base64url');
  const keyId = Buffer.from(
    hkdfSync('sha256', publicKeyRaw, Buffer.alloc(0), 'vegham-key-id', 6),
  ).toString('base64url');
  return { keyId, privateKey, publicKeyRaw };
}

export function generateServerPrivateKeyBase64Url(): string {
  const { privateKey } = generateKeyPairSync('x25519');
  const der = privateKey.export({ format: 'der', type: 'pkcs8' });
  return Buffer.from(der.subarray(der.length - 32)).toString('base64url');
}

export function deriveSessionKey(
  server: ServerKeyPair,
  clientPublicKeyBase64Url: string,
): Buffer {
  const clientRaw = Buffer.from(clientPublicKeyBase64Url, 'base64url');
  if (clientRaw.length !== 32) {
    throw new Error('Invalid client public key length.');
  }
  const clientPublic = createPublicKey({
    key: { kty: 'OKP', crv: 'X25519', x: clientRaw.toString('base64url') },
    format: 'jwk',
  });
  const shared = diffieHellman({ privateKey: server.privateKey, publicKey: clientPublic });
  const salt = Buffer.concat([clientRaw, server.publicKeyRaw]);
  return Buffer.from(hkdfSync('sha256', shared, salt, HKDF_INFO, 32));
}

export function encryptText(
  key: Buffer,
  plaintext: string,
  aad: string,
): EncryptedEnvelope {
  const nonce = randomBytes(NONCE_BYTES);
  const cipher = createCipheriv('aes-256-gcm', key, nonce);
  cipher.setAAD(Buffer.from(aad, 'utf8'));
  const body = Buffer.concat([cipher.update(plaintext, 'utf8'), cipher.final()]);
  const tag = cipher.getAuthTag();
  return {
    n: nonce.toString('base64url'),
    c: Buffer.concat([body, tag]).toString('base64url'),
  };
}

export function decryptText(
  key: Buffer,
  envelope: EncryptedEnvelope,
  aad: string,
): string {
  const nonce = Buffer.from(envelope.n, 'base64url');
  const sealed = Buffer.from(envelope.c, 'base64url');
  if (nonce.length !== NONCE_BYTES || sealed.length < TAG_BYTES) {
    throw new Error('Malformed envelope.');
  }
  const body = sealed.subarray(0, sealed.length - TAG_BYTES);
  const tag = sealed.subarray(sealed.length - TAG_BYTES);
  const decipher = createDecipheriv('aes-256-gcm', key, nonce);
  decipher.setAAD(Buffer.from(aad, 'utf8'));
  decipher.setAuthTag(tag);
  return Buffer.concat([decipher.update(body), decipher.final()]).toString('utf8');
}

export function isEnvelope(value: unknown): value is EncryptedEnvelope {
  if (value === null || typeof value !== 'object') {
    return false;
  }
  const candidate = value as Record<string, unknown>;
  return typeof candidate.n === 'string' && typeof candidate.c === 'string';
}
