import { HttpException, HttpStatus } from '@nestjs/common';

export class AppException extends HttpException {
  constructor(
    public readonly errorCode: string,
    message: string,
    status: HttpStatus,
  ) {
    super({ errorCode, message }, status);
  }
}

export interface CursorPayload {
  createdAt: string;
  id: string;
}

export function encodeCursor(createdAt: string, id: string): string {
  const raw = JSON.stringify({ createdAt, id });
  return Buffer.from(raw, 'utf8').toString('base64url');
}

export function decodeCursor(cursor?: string): CursorPayload | null {
  if (!cursor || typeof cursor !== 'string') {
    return null;
  }
  try {
    const parsed = JSON.parse(
      Buffer.from(cursor, 'base64url').toString('utf8'),
    ) as Partial<CursorPayload>;
    if (
      typeof parsed.createdAt === 'string' &&
      typeof parsed.id === 'string' &&
      parsed.id.length > 0 &&
      !Number.isNaN(Date.parse(parsed.createdAt))
    ) {
      return { createdAt: parsed.createdAt, id: parsed.id };
    }
    return null;
  } catch {
    return null;
  }
}

export function normalizeSearchText(input: string): string {
  return input.trim().toLowerCase().replace(/\s+/g, ' ');
}

export function toMinorUnits(amount: number): number {
  return Math.round(amount * 100);
}

export function fromMinorUnits(minorUnits: number): number {
  return Number((minorUnits / 100).toFixed(2));
}

export function clampPageLimit(limit?: number, fallback = 20, max = 50): number {
  if (!limit || !Number.isFinite(limit)) {
    return fallback;
  }
  return Math.max(1, Math.min(Math.floor(limit), max));
}

export function detectImageMimeType(buffer: Buffer): string | null {
  if (buffer.length < 12) {
    return null;
  }
  if (buffer[0] === 0xff && buffer[1] === 0xd8 && buffer[2] === 0xff) {
    return 'image/jpeg';
  }
  if (
    buffer[0] === 0x89 &&
    buffer[1] === 0x50 &&
    buffer[2] === 0x4e &&
    buffer[3] === 0x47
  ) {
    return 'image/png';
  }
  if (
    buffer.subarray(0, 4).toString('ascii') === 'RIFF' &&
    buffer.subarray(8, 12).toString('ascii') === 'WEBP'
  ) {
    return 'image/webp';
  }
  return null;
}
