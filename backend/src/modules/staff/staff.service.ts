import { HttpStatus, Injectable } from '@nestjs/common';
import { randomBytes } from 'crypto';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  AccountStatus,
  COLLECTIONS,
  ShopPagePermission,
  STAFF_LOGIN_DOMAIN,
  UserRole,
} from '../../common/constants/domain.constants';
import { AppException } from '../../common/utils/helpers';
import { resolveOwnerShopScope } from '../../common/utils/shop-access';
import { AuthUser } from '../../common/types/api.types';
import { AuditService } from '../audit/audit.service';
import { CreateStaffDto, UpdateStaffDto } from './dto/staff.dto';

export interface StaffResponse {
  uid: string;
  username: string;
  email: string;
  name: string;
  mobileNumber: string;
  role: UserRole;
  staffRole: string;
  allowedPages: ShopPagePermission[];
  shopId: string;
  accountStatus: AccountStatus;
  createdAt: string;
  updatedAt: string;
}

@Injectable()
export class StaffService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly audit: AuditService,
  ) {}

  private get users() {
    return this.firebase.firestore.collection(COLLECTIONS.USERS);
  }

  private generatePassword(): string {
    const raw = randomBytes(9).toString('base64url').replace(/[^A-Za-z0-9]/g, 'x');
    return `Vg@${raw.slice(0, 8)}9`;
  }

  private loginEmail(username: string): string {
    return `${username}@${STAFF_LOGIN_DOMAIN}`;
  }

  private generateUsername(name: string): string {
    const slug = name
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '.')
      .replace(/^\.+|\.+$/g, '')
      .slice(0, 22);
    const suffix = randomBytes(2).toString('hex').slice(0, 3);
    return `${slug.length >= 2 ? slug : 'staff'}.${suffix}`;
  }

  private toResponse(uid: string, data: Record<string, unknown>): StaffResponse {
    return {
      uid,
      username: (data.username as string) ?? '',
      email: (data.email as string) ?? '',
      name: (data.name as string) ?? '',
      mobileNumber: (data.mobileNumber as string) ?? '',
      role: (data.role as UserRole) ?? UserRole.SHOP_STAFF,
      staffRole: (data.staffRole as string) ?? 'Staff',
      allowedPages: Array.isArray(data.allowedPages)
        ? (data.allowedPages as ShopPagePermission[])
        : ['dashboard', 'profile'],
      shopId: (data.shopId as string) ?? '',
      accountStatus:
        (data.accountStatus as AccountStatus) ?? AccountStatus.ACTIVE,
      createdAt: (data.createdAt as string) ?? '',
      updatedAt: (data.updatedAt as string) ?? '',
    };
  }

  async list(user: AuthUser, shopId?: string): Promise<StaffResponse[]> {
    const targetShopId = resolveOwnerShopScope(user, shopId);
    const snap = await this.users
      .where('shopId', '==', targetShopId)
      .where('role', '==', UserRole.SHOP_STAFF)
      .get();

    const list = snap.docs.map((doc) =>
      this.toResponse(doc.id, doc.data() as Record<string, unknown>),
    );
    return list.sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async create(
    user: AuthUser,
    dto: CreateStaffDto,
  ): Promise<{ staff: StaffResponse; generatedPassword: string | null }> {
    const shopId = resolveOwnerShopScope(user, dto.shopId);
    const username = (dto.username?.trim() || this.generateUsername(dto.name)).toLowerCase();
    const email = this.loginEmail(username);
    const password = dto.password?.trim() || this.generatePassword();
    const wasGenerated = !dto.password?.trim();

    let createdAuthUser;
    try {
      createdAuthUser = await this.firebase.auth.createUser({
        email,
        password,
        displayName: dto.name.trim(),
        disabled: false,
      });
    } catch (err) {
      const code = (err as { code?: string }).code;
      if (code === 'auth/email-already-exists') {
        throw new AppException(
          'USERNAME_TAKEN',
          'This username is already taken. Choose another one.',
          HttpStatus.CONFLICT,
        );
      }
      throw new AppException(
        'STAFF_CREATE_FAILED',
        'Could not create staff login account.',
        HttpStatus.BAD_REQUEST,
      );
    }

    const now = new Date().toISOString();
    const profile = {
      id: createdAuthUser.uid,
      username,
      email,
      name: dto.name.trim(),
      mobileNumber: dto.mobileNumber?.trim() ?? '',
      role: UserRole.SHOP_STAFF,
      staffRole: dto.staffRole.trim(),
      allowedPages: dto.allowedPages,
      shopId,
      accountStatus: AccountStatus.ACTIVE,
      createdBy: user.uid,
      createdAt: now,
      updatedAt: now,
    };

    try {
      await this.firebase.auth.setCustomUserClaims(createdAuthUser.uid, {
        role: UserRole.SHOP_STAFF,
        shopId,
      });
      await this.users.doc(createdAuthUser.uid).set(profile);
    } catch {
      await this.firebase.auth.deleteUser(createdAuthUser.uid).catch(() => undefined);
      throw new AppException(
        'STAFF_CREATE_FAILED',
        'Could not create staff profile.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }

    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_CREATED',
      targetType: 'USER',
      targetId: createdAuthUser.uid,
      metadata: { shopId, staffRole: dto.staffRole, username },
    });

    return {
      staff: this.toResponse(createdAuthUser.uid, profile),
      generatedPassword: wasGenerated ? password : null,
    };
  }

  private async loadOwnedStaff(
    uid: string,
    user: AuthUser,
  ): Promise<{
    ref: FirebaseFirestore.DocumentReference;
    current: Record<string, unknown>;
    shopId: string;
  }> {
    const ref = this.users.doc(uid);
    const doc = await ref.get();
    if (!doc.exists) {
      throw new AppException(
        'STAFF_NOT_FOUND',
        'Staff member not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const current = doc.data() as Record<string, unknown>;
    if (current.role !== UserRole.SHOP_STAFF) {
      throw new AppException(
        'FORBIDDEN',
        'You cannot modify this account.',
        HttpStatus.FORBIDDEN,
      );
    }
    const shopId = resolveOwnerShopScope(user, current.shopId as string);
    return { ref, current, shopId };
  }

  async update(
    uid: string,
    user: AuthUser,
    dto: UpdateStaffDto,
  ): Promise<StaffResponse> {
    const { ref, current, shopId } = await this.loadOwnedStaff(uid, user);

    const authUpdates: {
      email?: string;
      password?: string;
      displayName?: string;
      disabled?: boolean;
    } = {};
    const username = dto.username?.trim().toLowerCase();
    if (username !== undefined && username !== current.username) {
      authUpdates.email = this.loginEmail(username);
    }
    if (dto.password !== undefined) authUpdates.password = dto.password.trim();
    if (dto.name !== undefined) authUpdates.displayName = dto.name.trim();
    if (dto.accountStatus !== undefined) {
      authUpdates.disabled = dto.accountStatus !== AccountStatus.ACTIVE;
    }
    if (Object.keys(authUpdates).length > 0) {
      try {
        await this.firebase.auth.updateUser(uid, authUpdates);
      } catch (err) {
        if ((err as { code?: string }).code === 'auth/email-already-exists') {
          throw new AppException(
            'USERNAME_TAKEN',
            'This username is already taken. Choose another one.',
            HttpStatus.CONFLICT,
          );
        }
        throw new AppException(
          'STAFF_UPDATE_FAILED',
          'Could not update staff login account.',
          HttpStatus.BAD_REQUEST,
        );
      }
    }

    if (
      dto.password !== undefined ||
      authUpdates.email !== undefined ||
      dto.accountStatus === AccountStatus.SUSPENDED
    ) {
      await this.firebase.auth.revokeRefreshTokens(uid);
    }

    const updates: Record<string, unknown> = {
      updatedAt: new Date().toISOString(),
    };
    if (dto.name !== undefined) updates.name = dto.name.trim();
    if (authUpdates.email !== undefined && username !== undefined) {
      updates.username = username;
      updates.email = authUpdates.email;
    }
    if (dto.mobileNumber !== undefined) {
      updates.mobileNumber = dto.mobileNumber.trim();
    }
    if (dto.staffRole !== undefined) updates.staffRole = dto.staffRole.trim();
    if (dto.allowedPages !== undefined) updates.allowedPages = dto.allowedPages;
    if (dto.accountStatus !== undefined) updates.accountStatus = dto.accountStatus;

    await ref.update(updates);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_UPDATED',
      targetType: 'USER',
      targetId: uid,
      metadata: {
        shopId,
        changed: Object.keys(updates).filter((key) => key !== 'updatedAt'),
        passwordChanged: dto.password !== undefined,
      },
    });

    return this.toResponse(uid, { ...current, ...updates });
  }

  async resetPassword(
    uid: string,
    user: AuthUser,
  ): Promise<{ generatedPassword: string }> {
    const { shopId } = await this.loadOwnedStaff(uid, user);
    const generatedPassword = this.generatePassword();
    await this.firebase.auth.updateUser(uid, { password: generatedPassword });
    await this.firebase.auth.revokeRefreshTokens(uid);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_PASSWORD_RESET',
      targetType: 'USER',
      targetId: uid,
      metadata: { shopId },
    });
    return { generatedPassword };
  }

  async remove(uid: string, user: AuthUser): Promise<{ deleted: boolean }> {
    const { ref, shopId } = await this.loadOwnedStaff(uid, user);
    await this.firebase.auth.deleteUser(uid).catch(() => undefined);
    await ref.delete();
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_DELETED',
      targetType: 'USER',
      targetId: uid,
      metadata: { shopId },
    });
    return { deleted: true };
  }
}
