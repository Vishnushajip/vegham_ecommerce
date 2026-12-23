import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { StorageService } from '../../infrastructure/storage/storage.service';
import { TtlCacheService } from '../../infrastructure/cache/ttl-cache.service';
import {
  ANALYTICS_RANGE_DAYS,
  COLLECTIONS,
  UserRole,
} from '../../common/constants/domain.constants';
import { AppException } from '../../common/utils/helpers';
import { mobileNumberVariants } from '../../common/utils/business-rules';
import { AuthUser } from '../../common/types/api.types';
import { AuditService } from '../audit/audit.service';
import { DashboardService } from '../dashboard/dashboard.service';
import { ViewSessionsService } from '../view-sessions/view-sessions.service';
import { DeleteShopDto, UpdateShopOwnerDto } from './dto/shop.dto';
import { ShopRecord } from './shops.service';

const DELETE_BATCH_SIZE = 400;

export interface ShopOwnerResponse {
  shop: ShopRecord;
  owner: { uid: string; name: string; email: string; mobileNumber: string };
  passwordChanged: boolean;
}

export interface ShopDeletionResponse {
  deleted: boolean;
  shopId: string;
  removed: {
    products: number;
    customers: number;
    orders: number;
    staff: number;
    roles: number;
    ownerAccount: boolean;
  };
}

@Injectable()
export class ShopAdministrationService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly storage: StorageService,
    private readonly cache: TtlCacheService,
    private readonly audit: AuditService,
    private readonly dashboard: DashboardService,
    private readonly viewSessions: ViewSessionsService,
  ) {}

  private get db() {
    return this.firebase.firestore;
  }

  private invalidateAnalytics(): void {
    this.cache.delete('analytics:shops');
    for (const days of ANALYTICS_RANGE_DAYS) {
      this.cache.delete(`analytics:platform:${days}`);
    }
  }

  private async loadShop(shopId: string): Promise<ShopRecord> {
    const doc = await this.db.collection(COLLECTIONS.SHOPS).doc(shopId).get();
    if (!doc.exists) {
      throw new AppException('SHOP_NOT_FOUND', 'Shop not found.', HttpStatus.NOT_FOUND);
    }
    return { id: doc.id, ...(doc.data() as Omit<ShopRecord, 'id'>) };
  }

  async getOwner(shopId: string): Promise<ShopOwnerResponse['owner']> {
    const shop = await this.loadShop(shopId);
    const ownerDoc = shop.ownerId
      ? await this.db.collection(COLLECTIONS.USERS).doc(shop.ownerId).get()
      : null;
    const owner = (ownerDoc?.data() ?? {}) as Record<string, unknown>;
    return {
      uid: shop.ownerId,
      name: (owner.name as string) ?? shop.ownerName,
      email: (owner.email as string) ?? '',
      mobileNumber: (owner.mobileNumber as string) ?? '',
    };
  }

  async updateOwner(
    shopId: string,
    dto: UpdateShopOwnerDto,
    admin: AuthUser,
  ): Promise<ShopOwnerResponse> {
    const shop = await this.loadShop(shopId);
    const userRef = this.db.collection(COLLECTIONS.USERS).doc(shop.ownerId ?? '');
    const userDoc = shop.ownerId ? await userRef.get() : null;
    if (!userDoc?.exists) {
      throw new AppException(
        'OWNER_NOT_FOUND',
        'This shop has no owner account to update.',
        HttpStatus.NOT_FOUND,
      );
    }
    const owner = userDoc.data() as Record<string, unknown>;
    if (owner.role !== UserRole.SHOP_OWNER) {
      throw new AppException(
        'OWNER_NOT_FOUND',
        'The linked account is not a shop owner.',
        HttpStatus.CONFLICT,
      );
    }

    const now = new Date().toISOString();
    const currentEmail = (owner.email as string) ?? '';
    const currentMobile = (owner.mobileNumber as string) ?? '';
    const authUpdates: { email?: string; password?: string; displayName?: string } = {};
    const userUpdates: Record<string, unknown> = {};
    const shopUpdates: Record<string, unknown> = {};
    const fields: string[] = [];

    if (dto.name !== undefined && dto.name !== owner.name) {
      authUpdates.displayName = dto.name;
      userUpdates.name = dto.name;
      shopUpdates.ownerName = dto.name;
      fields.push('name');
    }
    if (dto.email !== undefined && dto.email !== currentEmail) {
      authUpdates.email = dto.email;
      userUpdates.email = dto.email;
      if (shop.email === currentEmail) shopUpdates.email = dto.email;
      fields.push('email');
    }
    if (dto.mobileNumber !== undefined && dto.mobileNumber !== currentMobile) {
      userUpdates.mobileNumber = dto.mobileNumber;
      if (shop.mobileNumber === currentMobile) {
        await this.assertMobileAvailable(dto.mobileNumber, shopId);
        shopUpdates.mobileNumber = dto.mobileNumber;
      }
      fields.push('mobileNumber');
    }
    const passwordChanged = dto.password !== undefined;
    if (passwordChanged) {
      authUpdates.password = dto.password;
      userUpdates.passwordChangedAt = now;
      userUpdates.mustChangePassword = false;
    }

    if (fields.length === 0 && !passwordChanged) {
      return {
        shop,
        owner: {
          uid: shop.ownerId,
          name: (owner.name as string) ?? '',
          email: currentEmail,
          mobileNumber: currentMobile,
        },
        passwordChanged: false,
      };
    }

    if (Object.keys(authUpdates).length > 0) {
      try {
        await this.firebase.auth.updateUser(shop.ownerId, authUpdates);
      } catch (error) {
        const code = (error as { code?: string }).code ?? '';
        if (code === 'auth/email-already-exists') {
          throw new AppException(
            'EMAIL_IN_USE',
            'Another account already uses this email address.',
            HttpStatus.CONFLICT,
          );
        }
        if (code === 'auth/invalid-password' || code === 'auth/invalid-email') {
          throw new AppException(
            'INVALID_CREDENTIALS_INPUT',
            'The email or password was not accepted. Check it and try again.',
            HttpStatus.BAD_REQUEST,
          );
        }
        throw new AppException(
          'OWNER_UPDATE_FAILED',
          'Could not update the owner sign-in. Please try again.',
          HttpStatus.BAD_GATEWAY,
        );
      }
    }

    const batch = this.db.batch();
    batch.update(userRef, { ...userUpdates, updatedAt: now });
    if (Object.keys(shopUpdates).length > 0) {
      batch.update(this.db.collection(COLLECTIONS.SHOPS).doc(shopId), {
        ...shopUpdates,
        updatedAt: now,
      });
    }
    await batch.commit();
    if (passwordChanged || authUpdates.email !== undefined) {
      await this.firebase.auth.revokeRefreshTokens(shop.ownerId);
    }
    this.invalidateAnalytics();

    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      actorName: admin.name,
      action: 'SHOP_OWNER_UPDATED',
      targetType: 'USER',
      targetId: shop.ownerId,
      targetName: (userUpdates.name as string) ?? (owner.name as string) ?? '',
      shopId,
      metadata: { fields, passwordChanged },
    });

    const updatedShop = await this.loadShop(shopId);
    return {
      shop: updatedShop,
      owner: {
        uid: shop.ownerId,
        name: (userUpdates.name as string) ?? (owner.name as string) ?? '',
        email: (userUpdates.email as string) ?? currentEmail,
        mobileNumber: (userUpdates.mobileNumber as string) ?? currentMobile,
      },
      passwordChanged,
    };
  }

  private async assertMobileAvailable(mobileNumber: string, shopId: string): Promise<void> {
    const snapshot = await this.db
      .collection(COLLECTIONS.SHOPS)
      .where('mobileNumber', 'in', mobileNumberVariants(mobileNumber))
      .limit(2)
      .get();
    if (snapshot.docs.some((doc) => doc.id !== shopId)) {
      throw new AppException(
        'DUPLICATE_MOBILE_NUMBER',
        'Another shop is already registered with this mobile number.',
        HttpStatus.CONFLICT,
      );
    }
  }

  private async deleteWhere(
    collection: string,
    field: string,
    value: string,
    onDoc?: (data: Record<string, unknown>, id: string) => Promise<void> | void,
  ): Promise<number> {
    let removed = 0;
    for (;;) {
      const snap = await this.db
        .collection(collection)
        .where(field, '==', value)
        .limit(DELETE_BATCH_SIZE)
        .get();
      if (snap.empty) return removed;
      const batch = this.db.batch();
      for (const doc of snap.docs) {
        if (onDoc) await onDoc(doc.data() as Record<string, unknown>, doc.id);
        batch.delete(doc.ref);
      }
      await batch.commit();
      removed += snap.docs.length;
      if (snap.docs.length < DELETE_BATCH_SIZE) return removed;
    }
  }

  async deleteShop(
    shopId: string,
    dto: DeleteShopDto,
    admin: AuthUser,
  ): Promise<ShopDeletionResponse> {
    const shop = await this.loadShop(shopId);
    const expected = (shop.shopName ?? '').trim().toLowerCase();
    if (!expected || dto.confirmName.trim().toLowerCase() !== expected) {
      throw new AppException(
        'CONFIRMATION_MISMATCH',
        'Type the exact shop name to confirm deletion.',
        HttpStatus.BAD_REQUEST,
      );
    }

    await this.viewSessions.endForShop(shopId, 'SHOP_DELETED');

    const imagePaths: string[] = [];
    const products = await this.deleteWhere(COLLECTIONS.PRODUCTS, 'shopId', shopId, (data) => {
      if (typeof data.imagePath === 'string') imagePaths.push(data.imagePath);
    });
    const orders = await this.deleteWhere(COLLECTIONS.ORDERS, 'shopId', shopId);
    const customers = await this.deleteWhere(COLLECTIONS.CUSTOMERS, 'shopId', shopId);
    const roles = await this.deleteWhere(COLLECTIONS.ROLES, 'shopId', shopId);

    const staffSnap = await this.db
      .collection(COLLECTIONS.USERS)
      .where('shopId', '==', shopId)
      .get();
    const staffIds = staffSnap.docs
      .filter((doc) => (doc.data() as Record<string, unknown>).role === UserRole.SHOP_STAFF)
      .map((doc) => doc.id);
    for (const uid of staffIds) {
      await this.firebase.auth.deleteUser(uid).catch(() => undefined);
      await this.db.collection(COLLECTIONS.USERS).doc(uid).delete();
    }

    const deleteOwnerAccount = dto.deleteOwnerAccount !== false;
    let ownerAccount = false;
    if (shop.ownerId) {
      const ownerRef = this.db.collection(COLLECTIONS.USERS).doc(shop.ownerId);
      const ownerDoc = await ownerRef.get();
      const ownerData = (ownerDoc.data() ?? {}) as Record<string, unknown>;
      if (ownerDoc.exists && ownerData.role === UserRole.SHOP_OWNER) {
        if (deleteOwnerAccount) {
          await this.firebase.auth.deleteUser(shop.ownerId).catch(() => undefined);
          await ownerRef.delete();
          ownerAccount = true;
        } else {
          await ownerRef.update({ shopId: null, updatedAt: new Date().toISOString() });
        }
      }
    }

    await this.db.collection(COLLECTIONS.IAM_META).doc(`shop_${shopId}`).delete();
    await this.db.collection(COLLECTIONS.SHOPS).doc(shopId).delete();
    await Promise.all(
      [shop.photographPath, ...imagePaths].map((path) => this.storage.deleteFile(path)),
    );
    await this.dashboard.recomputeStats();
    this.invalidateAnalytics();

    const removed = {
      products,
      customers,
      orders,
      staff: staffIds.length,
      roles,
      ownerAccount,
    };
    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      actorName: admin.name,
      action: 'SHOP_DELETED',
      targetType: 'SHOP',
      targetId: shopId,
      targetName: shop.shopName,
      shopId,
      metadata: removed,
    });

    return { deleted: true, shopId, removed };
  }
}
