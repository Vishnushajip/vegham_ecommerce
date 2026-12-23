import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  AccountStatus,
  COLLECTIONS,
  RECENT_SIGN_IN_SECONDS,
  UserRole,
} from '../../common/constants/domain.constants';
import {
  ChangePasswordDto,
  UpdateOwnProfileDto,
  UpdatePreferencesDto,
} from '../iam/dto/iam.dto';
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

  private get users() {
    return this.firebase.firestore.collection(COLLECTIONS.USERS);
  }

  async getProfile(user: AuthUser) {
    const [shopDoc, userDoc] = await Promise.all([
      user.shopId
        ? this.firebase.firestore.collection(COLLECTIONS.SHOPS).doc(user.shopId).get()
        : Promise.resolve(null),
      this.users.doc(user.uid).get(),
    ]);
    const shop = shopDoc?.exists ? { id: shopDoc.id, ...shopDoc.data() } : null;
    const stored = (userDoc.data() ?? {}) as Record<string, unknown>;
    const { authTime: _authTime, ...profile } = user;
    return {
      user: {
        ...profile,
        jobTitle: (stored.jobTitle as string) ?? '',
        lastLoginAt: (stored.lastLoginAt as string | null) ?? null,
        passwordChangedAt: (stored.passwordChangedAt as string | null) ?? null,
        preferences: {
          sidebarCollapsed: false,
          reduceMotion: false,
          ...((stored.preferences as Record<string, unknown>) ?? {}),
        },
      },
      shop,
    };
  }

  async updateOwnProfile(user: AuthUser, dto: UpdateOwnProfileDto) {
    const updates: Record<string, unknown> = {};
    if (dto.name !== undefined) updates.name = dto.name;
    if (dto.mobileNumber !== undefined) updates.mobileNumber = dto.mobileNumber;
    if (Object.keys(updates).length > 0) {
      updates.updatedAt = new Date().toISOString();
      await this.users.doc(user.uid).update(updates);
      if (dto.name !== undefined) {
        await this.firebase.auth.updateUser(user.uid, { displayName: dto.name }).catch(() => undefined);
      }
      await this.audit.record({
        actorId: user.uid,
        actorRole: user.role,
        actorName: (updates.name as string) ?? user.name,
        shopId: user.shopId,
        action: 'PROFILE_UPDATED',
        targetType: 'USER',
        targetId: user.uid,
        targetName: (updates.name as string) ?? user.name,
        metadata: { changed: Object.keys(updates).filter((k) => k !== 'updatedAt') },
      });
    }
    return this.getProfile({ ...user, ...updates } as AuthUser);
  }

  async updatePreferences(user: AuthUser, dto: UpdatePreferencesDto) {
    const doc = await this.users.doc(user.uid).get();
    const current = ((doc.data() ?? {}).preferences as Record<string, unknown>) ?? {};
    const preferences = { sidebarCollapsed: false, reduceMotion: false, ...current };
    if (dto.sidebarCollapsed !== undefined) preferences.sidebarCollapsed = dto.sidebarCollapsed;
    if (dto.reduceMotion !== undefined) preferences.reduceMotion = dto.reduceMotion;
    await this.users.doc(user.uid).update({ preferences, updatedAt: new Date().toISOString() });
    return preferences;
  }

  async changePassword(user: AuthUser, dto: ChangePasswordDto) {
    const nowSeconds = Math.floor(Date.now() / 1000);
    if (!user.authTime || nowSeconds - user.authTime > RECENT_SIGN_IN_SECONDS) {
      throw new AppException(
        'RECENT_SIGN_IN_REQUIRED',
        'Please confirm your current password again before changing it.',
        HttpStatus.FORBIDDEN,
      );
    }
    try {
      await this.firebase.auth.updateUser(user.uid, { password: dto.newPassword });
    } catch {
      throw new AppException(
        'PASSWORD_CHANGE_FAILED',
        'Could not change the password. Please try again.',
        HttpStatus.BAD_GATEWAY,
      );
    }
    const now = new Date().toISOString();
    await this.users.doc(user.uid).update({
      mustChangePassword: false,
      passwordChangedAt: now,
      updatedAt: now,
    });
    await this.firebase.auth.revokeRefreshTokens(user.uid);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      actorName: user.name,
      shopId: user.shopId,
      action: 'PASSWORD_CHANGED',
      targetType: 'USER',
      targetId: user.uid,
      targetName: user.name,
    });
    return { changed: true };
  }

  async recordSignIn(user: AuthUser) {
    const now = new Date().toISOString();
    await this.users.doc(user.uid).update({ lastLoginAt: now });
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      actorName: user.name,
      shopId: user.shopId,
      action: 'SIGNED_IN',
      targetType: 'USER',
      targetId: user.uid,
      targetName: user.name,
    });
    return { lastLoginAt: now };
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
    await this.users.doc(user.uid).update({ sessionsRevokedAt: new Date().toISOString() });
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      actorName: user.name,
      shopId: user.shopId,
      action: 'SESSIONS_REVOKED',
      targetType: 'USER',
      targetId: user.uid,
      targetName: user.name,
    });
    return { revoked: true };
  }
}
