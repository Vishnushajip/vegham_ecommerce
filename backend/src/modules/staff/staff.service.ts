import { HttpStatus, Injectable } from '@nestjs/common';
import { randomBytes } from 'crypto';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  AccountStatus,
  COLLECTIONS,
  ShopPagePermission,
  UserRole,
} from '../../common/constants/domain.constants';
import { AppException } from '../../common/utils/helpers';
import { AuthUser } from '../../common/types/api.types';
import { AuditService } from '../audit/audit.service';
import { CreateStaffDto, UpdateStaffDto } from './dto/staff.dto';

export interface StaffResponse {
  uid: string;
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

  private resolveShopId(user: AuthUser, requestedShopId?: string): string {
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
    if (
      user.role === UserRole.SHOP_STAFF &&
      !user.allowedPages?.includes('staff')
    ) {
      throw new AppException(
        'FORBIDDEN',
        'Your assigned role does not permit managing staff.',
        HttpStatus.FORBIDDEN,
      );
    }
    if (!user.shopId) {
      throw new AppException(
        'SHOP_NOT_REGISTERED',
        'Please register your shop first.',
        HttpStatus.FORBIDDEN,
      );
    }
    return user.shopId;
  }

  private generatePassword(): string {
    const raw = randomBytes(9).toString('base64url').replace(/[^A-Za-z0-9]/g, 'x');
    return `Vg@${raw.slice(0, 8)}9`;
  }

  private generateEmail(name: string, shopId: string): string {
    const slug = name
      .toLowerCase()
      .replace(/[^a-z0-9]+/g, '.')
      .replace(/^\.+|\.+$/g, '')
      .slice(0, 20) || 'staff';
    const shortId = randomBytes(2).toString('hex');
    const shopSlug = shopId.replace(/[^a-z0-9]/gi, '').toLowerCase().slice(0, 6);
    return `${slug}.${shortId}@${shopSlug}.vegham.staff`;
  }

  private toResponse(uid: string, data: Record<string, unknown>): StaffResponse {
    return {
      uid,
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
    const targetShopId = this.resolveShopId(user, shopId);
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
    const shopId = this.resolveShopId(user, dto.shopId);
    const email = (dto.email?.trim() || this.generateEmail(dto.name, shopId))
      .toLowerCase();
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
          'EMAIL_EXISTS',
          'An account with this email already exists.',
          HttpStatus.CONFLICT,
        );
      }
      throw new AppException(
        'STAFF_CREATE_FAILED',
        'Could not create staff login account.',
        HttpStatus.BAD_REQUEST,
      );
    }

    await this.firebase.auth.setCustomUserClaims(createdAuthUser.uid, {
      role: UserRole.SHOP_STAFF,
      shopId,
      staffRole: dto.staffRole.trim(),
      allowedPages: dto.allowedPages,
    });

    const now = new Date().toISOString();
    const profile = {
      id: createdAuthUser.uid,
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

    await this.users.doc(createdAuthUser.uid).set(profile);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_CREATED',
      targetType: 'USER',
      targetId: createdAuthUser.uid,
      metadata: { shopId, staffRole: dto.staffRole },
    });

    return {
      staff: this.toResponse(createdAuthUser.uid, profile),
      generatedPassword: wasGenerated ? password : null,
    };
  }

  async update(
    uid: string,
    user: AuthUser,
    dto: UpdateStaffDto,
  ): Promise<StaffResponse> {
    const docRef = this.users.doc(uid);
    const doc = await docRef.get();
    if (!doc.exists) {
      throw new AppException(
        'STAFF_NOT_FOUND',
        'Staff member not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const current = doc.data() as Record<string, unknown>;
    const targetShopId = this.resolveShopId(user, current.shopId as string);
    if (
      current.role !== UserRole.SHOP_STAFF ||
      current.shopId !== targetShopId
    ) {
      throw new AppException(
        'FORBIDDEN',
        'You cannot modify this account.',
        HttpStatus.FORBIDDEN,
      );
    }

    const authUpdates: {
      email?: string;
      password?: string;
      displayName?: string;
      disabled?: boolean;
    } = {};
    if (dto.email !== undefined) authUpdates.email = dto.email.trim().toLowerCase();
    if (dto.password !== undefined) authUpdates.password = dto.password.trim();
    if (dto.name !== undefined) authUpdates.displayName = dto.name.trim();
    if (dto.accountStatus !== undefined) {
      authUpdates.disabled = dto.accountStatus !== AccountStatus.ACTIVE;
    }
    if (Object.keys(authUpdates).length > 0) {
      await this.firebase.auth.updateUser(uid, authUpdates);
    }

    const nextStaffRole = dto.staffRole?.trim() ?? (current.staffRole as string);
    const nextPages =
      dto.allowedPages ?? (current.allowedPages as ShopPagePermission[]);
    if (dto.staffRole !== undefined || dto.allowedPages !== undefined) {
      await this.firebase.auth.setCustomUserClaims(uid, {
        role: UserRole.SHOP_STAFF,
        shopId: targetShopId,
        staffRole: nextStaffRole,
        allowedPages: nextPages,
      });
    }

    if (dto.password !== undefined || dto.accountStatus === AccountStatus.SUSPENDED) {
      await this.firebase.auth.revokeRefreshTokens(uid);
    }

    const updates: Record<string, unknown> = {
      updatedAt: new Date().toISOString(),
    };
    if (dto.name !== undefined) updates.name = dto.name.trim();
    if (dto.email !== undefined) updates.email = dto.email.trim().toLowerCase();
    if (dto.mobileNumber !== undefined) {
      updates.mobileNumber = dto.mobileNumber.trim();
    }
    if (dto.staffRole !== undefined) updates.staffRole = nextStaffRole;
    if (dto.allowedPages !== undefined) updates.allowedPages = nextPages;
    if (dto.accountStatus !== undefined) updates.accountStatus = dto.accountStatus;

    await docRef.update(updates);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_UPDATED',
      targetType: 'USER',
      targetId: uid,
      metadata: { shopId: targetShopId },
    });

    return this.toResponse(uid, { ...current, ...updates });
  }

  async remove(uid: string, user: AuthUser): Promise<{ deleted: boolean }> {
    const docRef = this.users.doc(uid);
    const doc = await docRef.get();
    if (!doc.exists) {
      throw new AppException(
        'STAFF_NOT_FOUND',
        'Staff member not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const current = doc.data() as Record<string, unknown>;
    const targetShopId = this.resolveShopId(user, current.shopId as string);
    if (
      current.role !== UserRole.SHOP_STAFF ||
      current.shopId !== targetShopId
    ) {
      throw new AppException(
        'FORBIDDEN',
        'You cannot delete this account.',
        HttpStatus.FORBIDDEN,
      );
    }

    try {
      await this.firebase.auth.deleteUser(uid);
    } catch {
      // Account may already be removed from Firebase Auth
    }
    await docRef.delete();
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'STAFF_DELETED',
      targetType: 'USER',
      targetId: uid,
      metadata: { shopId: targetShopId },
    });

    return { deleted: true };
  }
}
