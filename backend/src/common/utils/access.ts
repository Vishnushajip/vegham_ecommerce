import { HttpStatus } from '@nestjs/common';
import { UserRole } from '../constants/domain.constants';
import { AccessScope } from '../constants/permissions';
import { AccessRequirement, PermissionRequirement } from '../decorators/auth.decorators';
import { AuthUser } from '../types/api.types';
import { AppException } from './helpers';

export function scopeOf(user: Pick<AuthUser, 'role'>): AccessScope {
  return user.role === UserRole.ADMIN ? AccessScope.PLATFORM : AccessScope.SHOP;
}

export function hasPermission(user: AuthUser, key: string): boolean {
  return user.permissions?.includes(key) ?? false;
}

export function satisfies(user: AuthUser, requirement: PermissionRequirement): boolean {
  const anyOf = typeof requirement === 'string' ? [requirement] : requirement;
  return anyOf.some((key) => hasPermission(user, key));
}

export function permissionDenied(message = 'You do not have permission to perform this action.'): AppException {
  return new AppException('PERMISSION_DENIED', message, HttpStatus.FORBIDDEN);
}

export function assertAccess(user: AuthUser, requirement: AccessRequirement): void {
  const needed =
    scopeOf(user) === AccessScope.PLATFORM ? requirement.platform : requirement.shop;
  if (needed === undefined || !satisfies(user, needed)) {
    throw permissionDenied();
  }
}

export function isSubset(granted: readonly string[], held: readonly string[]): boolean {
  const heldSet = new Set(held);
  return granted.every((key) => heldSet.has(key));
}
