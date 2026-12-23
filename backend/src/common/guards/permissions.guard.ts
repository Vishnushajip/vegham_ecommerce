import { CanActivate, ExecutionContext, HttpStatus, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { ACCESS_KEY, AccessRequirement } from '../decorators/auth.decorators';
import { AuthUser } from '../types/api.types';
import { assertAccess } from '../utils/access';
import { AppException } from '../utils/helpers';

@Injectable()
export class PermissionsGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const requirement = this.reflector.getAllAndOverride<AccessRequirement>(ACCESS_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (!requirement) return true;

    const user = context.switchToHttp().getRequest<{ user?: AuthUser }>().user;
    if (!user) {
      throw new AppException('UNAUTHORIZED', 'Authentication required.', HttpStatus.UNAUTHORIZED);
    }
    assertAccess(user, requirement);
    return true;
  }
}
