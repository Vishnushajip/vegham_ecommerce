import {
  clampPageLimit,
  decodeCursor,
  detectImageMimeType,
  encodeCursor,
  fromMinorUnits,
  normalizeSearchText,
  toMinorUnits,
} from '../src/common/utils/helpers';
import { RolesGuard } from '../src/common/guards/roles.guard';
import { Reflector } from '@nestjs/core';
import { ExecutionContext, HttpStatus } from '@nestjs/common';
import { UserRole } from '../src/common/constants/domain.constants';
import { TtlCacheService } from '../src/infrastructure/cache/ttl-cache.service';

describe('Backend Helpers', () => {
  it('encodes and decodes cursor safely', () => {
    const iso = '2026-12-20T10:00:00.000Z';
    const cursor = encodeCursor(iso, 'shop-123');
    const decoded = decodeCursor(cursor);
    expect(decoded).toEqual({ createdAt: iso, id: 'shop-123' });
  });

  it('returns null for invalid cursor', () => {
    expect(decodeCursor('not-valid-base64!!!')).toBeNull();
    expect(decodeCursor(undefined)).toBeNull();
  });

  it('converts prices to and from integer minor units', () => {
    expect(toMinorUnits(149.99)).toBe(14999);
    expect(fromMinorUnits(14999)).toBe(149.99);
  });

  it('normalizes search text', () => {
    expect(normalizeSearchText('  FreshMart   Express  ')).toBe('freshmart express');
  });

  it('clamps pagination limits', () => {
    expect(clampPageLimit(undefined)).toBe(20);
    expect(clampPageLimit(0)).toBe(20);
    expect(clampPageLimit(-5)).toBe(1);
    expect(clampPageLimit(999)).toBe(50);
  });

  it('detects allowed image magic bytes', () => {
    const png = Buffer.from([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, 0, 0, 0, 0]);
    const jpg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 0, 0, 0, 0, 0, 0, 0]);
    const bad = Buffer.from([0x01, 0x02, 0x03, 0x04, 0, 0, 0, 0, 0, 0, 0, 0]);
    expect(detectImageMimeType(png)).toBe('image/png');
    expect(detectImageMimeType(jpg)).toBe('image/jpeg');
    expect(detectImageMimeType(bad)).toBeNull();
  });
});

describe('RolesGuard', () => {
  const createCtx = (role?: UserRole) =>
    ({
      getHandler: () => ({}),
      getClass: () => ({}),
      switchToHttp: () => ({
        getRequest: () => ({
          user: role ? { uid: 'u1', role } : undefined,
        }),
      }),
    }) as unknown as ExecutionContext;

  it('allows matching role', () => {
    const reflector = {
      getAllAndOverride: jest.fn().mockReturnValue([UserRole.ADMIN]),
    } as unknown as Reflector;
    const guard = new RolesGuard(reflector);
    expect(guard.canActivate(createCtx(UserRole.ADMIN))).toBe(true);
  });

  it('throws 403 for mismatched role', () => {
    const reflector = {
      getAllAndOverride: jest.fn().mockReturnValue([UserRole.ADMIN]),
    } as unknown as Reflector;
    const guard = new RolesGuard(reflector);
    expect(() => guard.canActivate(createCtx(UserRole.SHOP_OWNER))).toThrow(
      expect.objectContaining({ status: HttpStatus.FORBIDDEN }),
    );
  });

  it('throws 401 when user is missing', () => {
    const reflector = {
      getAllAndOverride: jest.fn().mockReturnValue([UserRole.ADMIN]),
    } as unknown as Reflector;
    const guard = new RolesGuard(reflector);
    expect(() => guard.canActivate(createCtx(undefined))).toThrow(
      expect.objectContaining({ status: HttpStatus.UNAUTHORIZED }),
    );
  });
});

describe('TtlCacheService', () => {
  it('stores, returns, and invalidates entries by prefix', () => {
    const cache = new TtlCacheService();
    cache.set('categories:all', ['a'], 5000);
    cache.set('dashboard:summary', { total: 1 }, 5000);
    expect(cache.get('categories:all')).toEqual(['a']);
    cache.deleteByPrefix('categories:');
    expect(cache.get('categories:all')).toBeNull();
    expect(cache.get('dashboard:summary')).toEqual({ total: 1 });
  });
});
