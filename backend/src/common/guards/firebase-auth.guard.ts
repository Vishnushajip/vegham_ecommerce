import {
  CanActivate,
  ExecutionContext,
  HttpStatus,
  Injectable,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Request } from 'express';
import {
  ALLOW_PENDING_PASSWORD_KEY,
  IS_PUBLIC_KEY,
  VIEW_SESSION_CONTROL_KEY,
} from '../decorators/auth.decorators';
import {
  AccountStatus,
  COLLECTIONS,
  UserRole,
  VIEW_SESSION_HEADER,
} from '../constants/domain.constants';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { AppException } from '../utils/helpers';
import { AuthUser } from '../types/api.types';
import { AccessResolverService } from '../../modules/iam/access-resolver.service';
import { ViewSessionsService } from '../../modules/view-sessions/view-sessions.service';

const READ_METHODS = new Set(['GET', 'HEAD']);

interface AuthenticatedRequest extends Request {
  user?: AuthUser;
}

@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly firebase: FirebaseAdminService,
    private readonly access: AccessResolverService,
    private readonly viewSessions: ViewSessionsService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const isPublic = this.reflector.getAllAndOverride<boolean>(IS_PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) {
      return true;
    }

    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const authHeader = request.headers.authorization;
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppException(
        'UNAUTHORIZED',
        'Missing or invalid authorization token.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const token = authHeader.slice(7).trim();
    if (!token) {
      throw new AppException(
        'UNAUTHORIZED',
        'Authorization token is empty.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    let decoded;
    try {
      decoded = await this.firebase.auth.verifyIdToken(token, true);
    } catch {
      throw new AppException(
        'TOKEN_INVALID_OR_EXPIRED',
        'Authentication token is invalid, expired, or revoked.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const userDoc = await this.firebase.firestore
      .collection(COLLECTIONS.USERS)
      .doc(decoded.uid)
      .get();

    if (!userDoc.exists) {
      throw new AppException(
        'USER_PROFILE_NOT_FOUND',
        'User profile not found. Please complete registration.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const data = userDoc.data() as Record<string, unknown>;
    const accountStatus = (data.accountStatus as AccountStatus) ?? AccountStatus.ACTIVE;
    if (accountStatus !== AccountStatus.ACTIVE) {
      throw new AppException(
        'ACCOUNT_SUSPENDED',
        'Your account has been suspended.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const role = (data.role as UserRole) ?? UserRole.SHOP_OWNER;
    const resolved = await this.access.resolve(data);
    const mustChangePassword = data.mustChangePassword === true;

    request.user = {
      uid: decoded.uid,
      email: (data.email as string) ?? decoded.email ?? '',
      name: (data.name as string) ?? '',
      mobileNumber: (data.mobileNumber as string) ?? '',
      role,
      shopId: (data.shopId as string | null) ?? null,
      accountStatus,
      username: (data.username as string | null) ?? null,
      staffRole:
        (data.staffRole as string | null) ??
        (role === UserRole.SHOP_STAFF ? resolved.roles[0]?.name ?? null : null),
      allowedPages: resolved.allowedPages,
      scope: resolved.scope,
      permissions: resolved.permissions,
      roles: resolved.roles,
      isSuperAdmin: resolved.isSuperAdmin,
      mustChangePassword,
      authTime: typeof decoded.auth_time === 'number' ? decoded.auth_time : undefined,
    };

    const allowsPendingPassword = this.reflector.getAllAndOverride<boolean>(
      ALLOW_PENDING_PASSWORD_KEY,
      [context.getHandler(), context.getClass()],
    );
    if (mustChangePassword && !allowsPendingPassword) {
      throw new AppException(
        'PASSWORD_CHANGE_REQUIRED',
        'Please set a new password before continuing.',
        HttpStatus.FORBIDDEN,
      );
    }

    const viewToken = request.header(VIEW_SESSION_HEADER);
    const controlsViewSession = this.reflector.getAllAndOverride<boolean>(
      VIEW_SESSION_CONTROL_KEY,
      [context.getHandler(), context.getClass()],
    );
    if (viewToken && !controlsViewSession) {
      request.user = await this.viewSessions.impersonate(request.user, viewToken);
      if (!READ_METHODS.has(request.method.toUpperCase())) {
        throw new AppException(
          'VIEW_ONLY_SESSION',
          'This is a read-only view of the shop. Changes are disabled.',
          HttpStatus.FORBIDDEN,
        );
      }
    }

    return true;
  }
}
