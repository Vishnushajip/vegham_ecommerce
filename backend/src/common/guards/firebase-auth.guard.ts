import {
  CanActivate,
  ExecutionContext,
  HttpStatus,
  Injectable,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { Request } from 'express';
import { IS_PUBLIC_KEY } from '../decorators/auth.decorators';
import {
  AccountStatus,
  COLLECTIONS,
  UserRole,
} from '../constants/domain.constants';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { AppException } from '../utils/helpers';
import { AuthUser } from '../types/api.types';

interface AuthenticatedRequest extends Request {
  user?: AuthUser;
}

@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly reflector: Reflector,
    private readonly firebase: FirebaseAdminService,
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
    const allowedPages = Array.isArray(data.allowedPages)
      ? (data.allowedPages as AuthUser['allowedPages'])
      : undefined;

    request.user = {
      uid: decoded.uid,
      email: (data.email as string) ?? decoded.email ?? '',
      name: (data.name as string) ?? '',
      mobileNumber: (data.mobileNumber as string) ?? '',
      role,
      shopId: (data.shopId as string | null) ?? null,
      accountStatus,
      username: (data.username as string | null) ?? null,
      staffRole: (data.staffRole as string | null) ?? null,
      allowedPages,
    };

    return true;
  }
}
