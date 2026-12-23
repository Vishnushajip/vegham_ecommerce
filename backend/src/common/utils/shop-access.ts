import { HttpStatus } from '@nestjs/common';
import {
  ShopPagePermission,
  UserRole,
} from '../constants/domain.constants';
import { AuthUser } from '../types/api.types';
import { AppException } from './helpers';

export function resolveTenantShopId(
  user: AuthUser,
  requestedShopId?: string,
): string {
  if (user.role === UserRole.ADMIN) {
    if (!requestedShopId) {
      throw new AppException(
        'SHOP_ID_REQUIRED',
        'Shop ID is required.',
        HttpStatus.BAD_REQUEST,
      );
    }
    return requestedShopId;
  }

  if (!user.shopId) {
    throw new AppException(
      'SHOP_NOT_REGISTERED',
      'Please register your shop first.',
      HttpStatus.FORBIDDEN,
    );
  }

  if (requestedShopId && requestedShopId !== user.shopId) {
    throw new AppException(
      'FORBIDDEN',
      'You can only access data of your own shop.',
      HttpStatus.FORBIDDEN,
    );
  }

  return user.shopId;
}

export function resolveShopScope(
  user: AuthUser,
  pages: ShopPagePermission[],
  requestedShopId?: string,
): string {
  if (
    user.role === UserRole.SHOP_STAFF &&
    pages.length > 0 &&
    !pages.some((page) => user.allowedPages?.includes(page))
  ) {
    throw new AppException(
      'FORBIDDEN',
      'Your assigned role does not permit viewing this data.',
      HttpStatus.FORBIDDEN,
    );
  }
  return resolveTenantShopId(user, requestedShopId);
}

export function resolveOwnerShopScope(
  user: AuthUser,
  requestedShopId?: string,
): string {
  if (user.role === UserRole.SHOP_STAFF) {
    throw new AppException(
      'FORBIDDEN',
      'Only the shop owner can manage staff accounts.',
      HttpStatus.FORBIDDEN,
    );
  }
  return resolveTenantShopId(user, requestedShopId);
}
