import { SetMetadata, createParamDecorator, ExecutionContext } from '@nestjs/common';
import { UserRole } from '../constants/domain.constants';
import { AuthUser } from '../types/api.types';

export const IS_PUBLIC_KEY = 'isPublic';
export const ROLES_KEY = 'roles';

export const ACCESS_KEY = 'access';
export const ALLOW_PENDING_PASSWORD_KEY = 'allowPendingPassword';
export const VIEW_SESSION_CONTROL_KEY = 'viewSessionControl';

export type PermissionRequirement = string | readonly string[];

export interface AccessRequirement {
  platform?: PermissionRequirement;
  shop?: PermissionRequirement;
}

export const Public = () => SetMetadata(IS_PUBLIC_KEY, true);
export const RequireAccess = (requirement: AccessRequirement) =>
  SetMetadata(ACCESS_KEY, requirement);
export const AllowPendingPasswordChange = () =>
  SetMetadata(ALLOW_PENDING_PASSWORD_KEY, true);
export const ViewSessionControl = () =>
  SetMetadata(VIEW_SESSION_CONTROL_KEY, true);
export const Roles = (...roles: UserRole[]) => SetMetadata(ROLES_KEY, roles);

export const CurrentUser = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): AuthUser => {
    const request = ctx.switchToHttp().getRequest<{ user: AuthUser }>();
    return request.user;
  },
);
