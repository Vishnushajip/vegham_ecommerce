import { HttpStatus } from '@nestjs/common';
import { UserRole } from '../../common/constants/domain.constants';
import { AccessScope } from '../../common/constants/permissions';
import { AuthUser } from '../../common/types/api.types';
import { scopeOf } from '../../common/utils/access';
import { AppException } from '../../common/utils/helpers';

export interface IamContext {
  scope: AccessScope;
  shopId: string | null;
  actor: AuthUser;
}

export function iamContextFor(actor: AuthUser): IamContext {
  const scope = scopeOf(actor);
  if (scope === AccessScope.SHOP && !actor.shopId) {
    throw new AppException(
      'SHOP_NOT_REGISTERED',
      'Please register your shop first.',
      HttpStatus.FORBIDDEN,
    );
  }
  return { scope, shopId: scope === AccessScope.SHOP ? actor.shopId : null, actor };
}

export function memberAccountType(scope: AccessScope): UserRole {
  return scope === AccessScope.PLATFORM ? UserRole.ADMIN : UserRole.SHOP_STAFF;
}

export function presetRoleId(context: Pick<IamContext, 'scope' | 'shopId'>, key: string): string {
  return context.scope === AccessScope.PLATFORM
    ? `platform_${key}`
    : `shop_${context.shopId}_${key}`;
}

export function auditBase(context: IamContext) {
  return {
    actorId: context.actor.uid,
    actorRole: context.actor.role,
    actorName: context.actor.name,
    shopId: context.shopId,
  };
}
