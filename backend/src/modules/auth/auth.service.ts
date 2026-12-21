import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  AccountStatus,
  COLLECTIONS,
  UserRole,
} from '../../common/constants/domain.constants';
import { AppException } from '../../common/utils/helpers';
import { AuthUser } from '../../common/types/api.types';
import { RegisterOwnerDto } from './dto/register-owner.dto';
import { AuditService } from '../audit/audit.service';

@Injectable()
export class AuthService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly audit: AuditService,
  ) {}

  async getProfile(user: AuthUser) {
    let shop = null;
    if (user.shopId) {
      const shopDoc = await this.firebase.firestore
        .collection(COLLECTIONS.SHOPS)
        .doc(user.shopId)
        .get();
      if (shopDoc.exists) {
        shop = { id: shopDoc.id, ...shopDoc.data() };
      }
    }
    return {
      user,
      shop,
    };
  }

  async registerOwnerFromToken(
    authHeader: string | undefined,
    dto: RegisterOwnerDto,
  ): Promise<AuthUser> {
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      throw new AppException(
        'UNAUTHORIZED',
        'Missing or invalid authorization token.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const token = authHeader.slice(7).trim();
    let decoded;
    try {
      decoded = await this.firebase.auth.verifyIdToken(token, true);
    } catch {
      throw new AppException(
        'TOKEN_INVALID_OR_EXPIRED',
        'Authentication token is invalid or expired.',
        HttpStatus.UNAUTHORIZED,
      );
    }

    const userRef = this.firebase.firestore
      .collection(COLLECTIONS.USERS)
      .doc(decoded.uid);

    const existing = await userRef.get();
    if (existing.exists) {
      const data = existing.data() as Record<string, unknown>;
      return {
        uid: decoded.uid,
        email: (data.email as string) ?? dto.email,
        name: (data.name as string) ?? dto.name,
        mobileNumber: (data.mobileNumber as string) ?? dto.mobileNumber,
        role: (data.role as UserRole) ?? UserRole.SHOP_OWNER,
        shopId: (data.shopId as string | null) ?? null,
        accountStatus:
          (data.accountStatus as AccountStatus) ?? AccountStatus.ACTIVE,
      };
    }

    const now = new Date().toISOString();
    const email = (decoded.email ?? dto.email).trim().toLowerCase();
    const profile = {
      id: decoded.uid,
      email,
      name: dto.name,
      mobileNumber: dto.mobileNumber,
      role: UserRole.SHOP_OWNER,
      shopId: null,
      accountStatus: AccountStatus.ACTIVE,
      createdAt: now,
      updatedAt: now,
    };

    await userRef.set(profile);
    await this.audit.record({
      actorId: decoded.uid,
      actorRole: UserRole.SHOP_OWNER,
      action: 'OWNER_REGISTERED',
      targetType: 'USER',
      targetId: decoded.uid,
    });

    return {
      uid: profile.id,
      email: profile.email,
      name: profile.name,
      mobileNumber: profile.mobileNumber,
      role: profile.role,
      shopId: profile.shopId,
      accountStatus: profile.accountStatus,
    };
  }

  async revokeSession(user: AuthUser): Promise<{ revoked: boolean }> {
    await this.firebase.auth.revokeRefreshTokens(user.uid);
    return { revoked: true };
  }
}
