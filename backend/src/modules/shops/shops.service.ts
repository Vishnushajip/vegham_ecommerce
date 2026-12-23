import { HttpStatus, Injectable } from '@nestjs/common';
import { FieldPath } from 'firebase-admin/firestore';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  COLLECTIONS,
  DEFAULT_PAGE_LIMIT,
  DeliveryZone,
  MAX_PAGE_LIMIT,
  ShopApprovalStatus,
  UserRole,
} from '../../common/constants/domain.constants';
import {
  AppException,
  clampPageLimit,
  decodeCursor,
  normalizeSearchText,
} from '../../common/utils/helpers';
import {
  changedFields,
  isImagePathOwnedBy,
  matchesSearchTerm,
  mobileNumberVariants,
} from '../../common/utils/business-rules';
import { scanPage } from '../../common/utils/paged-scan';
import { AuthUser, PaginatedResult } from '../../common/types/api.types';
import { CreateShopDto, UpdateShopDto } from './dto/shop.dto';
import { DashboardService } from '../dashboard/dashboard.service';
import { CategoriesService } from '../categories/categories.service';
import { AuditService } from '../audit/audit.service';

export interface ShopRecord {
  id: string;
  ownerId: string;
  ownerName: string;
  shopName: string;
  shopNameNormalized: string;
  mobileNumber: string;
  email: string;
  categoryId: string;
  address: string;
  deliveryZone: DeliveryZone;
  photographPath: string | null;
  latitude: number;
  longitude: number;
  approvalStatus: ShopApprovalStatus;
  isActive: boolean;
  rejectionReason: string | null;
  approvedBy: string | null;
  approvedAt: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface ShopFilterQuery {
  categoryId?: string;
  deliveryZone?: string;
  approvalStatus?: string;
  isActive?: string;
  search?: string;
  cursor?: string;
  limit?: number;
}

@Injectable()
export class ShopsService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly dashboard: DashboardService,
    private readonly categories: CategoriesService,
    private readonly audit: AuditService,
  ) {}

  private get collection() {
    return this.firebase.firestore.collection(COLLECTIONS.SHOPS);
  }

  async list(query: ShopFilterQuery): Promise<PaginatedResult<ShopRecord>> {
    const limit = clampPageLimit(query.limit, DEFAULT_PAGE_LIMIT, MAX_PAGE_LIMIT);
    let ref: FirebaseFirestore.Query = this.collection;

    if (query.categoryId) {
      ref = ref.where('categoryId', '==', query.categoryId);
    }
    if (query.deliveryZone) {
      ref = ref.where('deliveryZone', '==', query.deliveryZone);
    }
    if (query.approvalStatus) {
      ref = ref.where('approvalStatus', '==', query.approvalStatus);
    }
    if (query.isActive === 'true' || query.isActive === 'false') {
      ref = ref.where('isActive', '==', query.isActive === 'true');
    }

    const term = query.search ? normalizeSearchText(query.search) : '';

    ref = ref
      .orderBy('createdAt', 'desc')
      .orderBy(FieldPath.documentId(), 'desc');

    return scanPage<ShopRecord>({
      query: ref,
      startAfter: decodeCursor(query.cursor),
      limit,
      toEntry: (doc) => {
        const shop = { id: doc.id, ...(doc.data() as Omit<ShopRecord, 'id'>) };
        return { id: doc.id, createdAt: shop.createdAt, value: shop };
      },
      matches: term
        ? (shop) =>
            matchesSearchTerm(
              term,
              [shop.shopNameNormalized, shop.ownerName, shop.email, shop.address],
              [shop.mobileNumber],
            )
        : undefined,
    });
  }

  private async assertShopCategory(categoryId: string): Promise<void> {
    if (!(await this.categories.exists(categoryId, 'SHOP'))) {
      throw new AppException(
        'INVALID_CATEGORY',
        'Selected shop category does not exist.',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  private assertPhotoPathAllowed(
    photographPath: string | null | undefined,
    user: AuthUser,
  ): void {
    if (
      photographPath &&
      user.role !== UserRole.ADMIN &&
      !isImagePathOwnedBy(photographPath, 'shops', user.uid)
    ) {
      throw new AppException(
        'INVALID_IMAGE_PATH',
        'The shop photograph must be uploaded from this account.',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  private async assertMobileAvailable(
    mobileNumber: string,
    tx?: FirebaseFirestore.Transaction,
    excludeShopId?: string,
  ): Promise<void> {
    const query = this.collection
      .where('mobileNumber', 'in', mobileNumberVariants(mobileNumber))
      .limit(2);
    const snapshot = tx ? await tx.get(query) : await query.get();
    if (snapshot.docs.some((doc) => doc.id !== excludeShopId)) {
      throw new AppException(
        'DUPLICATE_MOBILE_NUMBER',
        'Another shop is already registered with this mobile number.',
        HttpStatus.CONFLICT,
      );
    }
  }

  private assertShopMember(
    shopId: string,
    ownerId: string,
    user: AuthUser,
    message: string,
  ): void {
    const isMember =
      user.role === UserRole.ADMIN ||
      user.shopId === shopId ||
      (user.role === UserRole.SHOP_OWNER && ownerId === user.uid);
    if (!isMember) {
      throw new AppException('FORBIDDEN', message, HttpStatus.FORBIDDEN);
    }
  }

  private recordShopEvent(
    actor: AuthUser,
    action: string,
    shopId: string,
    shopName: string,
    metadata?: Record<string, unknown>,
  ): Promise<void> {
    return this.audit.record({
      actorId: actor.uid,
      actorRole: actor.role,
      actorName: actor.name,
      action,
      targetType: 'SHOP',
      targetId: shopId,
      targetName: shopName,
      shopId,
      metadata,
    });
  }

  async getById(shopId: string, user: AuthUser): Promise<ShopRecord> {
    const doc = await this.collection.doc(shopId).get();
    if (!doc.exists) {
      throw new AppException(
        'SHOP_NOT_FOUND',
        'Shop not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const shop = { id: doc.id, ...(doc.data() as Omit<ShopRecord, 'id'>) };
    this.assertShopMember(
      shopId,
      shop.ownerId,
      user,
      'You do not have access to this shop.',
    );
    return shop;
  }

  async getMyShop(user: AuthUser): Promise<ShopRecord | null> {
    if (!user.shopId) {
      const snap = await this.collection
        .where('ownerId', '==', user.uid)
        .limit(1)
        .get();
      if (snap.empty) {
        return null;
      }
      const doc = snap.docs[0];
      return { id: doc.id, ...(doc.data() as Omit<ShopRecord, 'id'>) };
    }
    const doc = await this.collection.doc(user.shopId).get();
    if (!doc.exists) {
      return null;
    }
    return { id: doc.id, ...(doc.data() as Omit<ShopRecord, 'id'>) };
  }

  async registerByOwner(
    user: AuthUser,
    dto: CreateShopDto,
  ): Promise<ShopRecord> {
    if (user.shopId) {
      throw new AppException(
        'SHOP_ALREADY_EXISTS',
        'You have already registered a shop.',
        HttpStatus.CONFLICT,
      );
    }

    await this.assertShopCategory(dto.categoryId);
    this.assertPhotoPathAllowed(dto.photographPath, user);

    const now = new Date().toISOString();
    const shopRef = this.collection.doc();
    const userRef = this.firebase.firestore
      .collection(COLLECTIONS.USERS)
      .doc(user.uid);

    const shopData: Omit<ShopRecord, 'id'> = {
      ownerId: user.uid,
      ownerName: dto.ownerName,
      shopName: dto.shopName,
      shopNameNormalized: normalizeSearchText(dto.shopName),
      mobileNumber: dto.mobileNumber,
      email: dto.email,
      categoryId: dto.categoryId,
      address: dto.address,
      deliveryZone: dto.deliveryZone,
      photographPath: dto.photographPath ?? null,
      latitude: dto.latitude,
      longitude: dto.longitude,
      approvalStatus: ShopApprovalStatus.PENDING,
      isActive: false,
      rejectionReason: null,
      approvedBy: null,
      approvedAt: null,
      createdAt: now,
      updatedAt: now,
    };

    await this.firebase.firestore.runTransaction(async (tx) => {
      const userSnap = await tx.get(userRef);
      const ownedShops = await tx.get(
        this.collection.where('ownerId', '==', user.uid).limit(1),
      );
      if ((userSnap.exists && userSnap.get('shopId')) || !ownedShops.empty) {
        throw new AppException(
          'SHOP_ALREADY_EXISTS',
          'A shop is already registered for this account.',
          HttpStatus.CONFLICT,
        );
      }
      await this.assertMobileAvailable(dto.mobileNumber, tx);

      tx.set(shopRef, shopData);
      tx.update(userRef, { shopId: shopRef.id, updatedAt: now });
      this.dashboard.applyDeltaInTransaction(tx, {
        totalShops: 1,
        pendingShops: 1,
      });
    });

    await this.recordShopEvent(
      user,
      'SHOP_REGISTERED',
      shopRef.id,
      shopData.shopName,
    );

    return { id: shopRef.id, ...shopData };
  }

  async createByAdmin(admin: AuthUser, dto: CreateShopDto): Promise<ShopRecord> {
    await this.assertShopCategory(dto.categoryId);

    const now = new Date().toISOString();
    const shopRef = this.collection.doc();
    const approvalStatus = dto.approvalStatus ?? ShopApprovalStatus.APPROVED;
    const isActive =
      approvalStatus === ShopApprovalStatus.APPROVED
        ? (dto.isActive ?? true)
        : false;

    const shopData: Omit<ShopRecord, 'id'> = {
      ownerId: admin.uid,
      ownerName: dto.ownerName,
      shopName: dto.shopName,
      shopNameNormalized: normalizeSearchText(dto.shopName),
      mobileNumber: dto.mobileNumber,
      email: dto.email,
      categoryId: dto.categoryId,
      address: dto.address,
      deliveryZone: dto.deliveryZone,
      photographPath: dto.photographPath ?? null,
      latitude: dto.latitude,
      longitude: dto.longitude,
      approvalStatus,
      isActive,
      rejectionReason: null,
      approvedBy:
        approvalStatus === ShopApprovalStatus.APPROVED ? admin.uid : null,
      approvedAt:
        approvalStatus === ShopApprovalStatus.APPROVED ? now : null,
      createdAt: now,
      updatedAt: now,
    };

    const deltas: Record<string, number> = { totalShops: 1 };
    if (approvalStatus === ShopApprovalStatus.PENDING) {
      deltas.pendingShops = 1;
    } else if (approvalStatus === ShopApprovalStatus.REJECTED) {
      deltas.rejectedShops = 1;
    } else if (approvalStatus === ShopApprovalStatus.APPROVED && isActive) {
      deltas.activeShops = 1;
    }

    await this.firebase.firestore.runTransaction(async (tx) => {
      await this.assertMobileAvailable(dto.mobileNumber, tx);
      tx.set(shopRef, shopData);
      this.dashboard.applyDeltaInTransaction(tx, deltas);
    });

    await this.recordShopEvent(
      admin,
      'SHOP_CREATED_BY_ADMIN',
      shopRef.id,
      shopData.shopName,
    );

    return { id: shopRef.id, ...shopData };
  }

  async update(
    shopId: string,
    dto: UpdateShopDto,
    user: AuthUser,
  ): Promise<ShopRecord> {
    const docRef = this.collection.doc(shopId);
    const doc = await docRef.get();
    if (!doc.exists) {
      throw new AppException(
        'SHOP_NOT_FOUND',
        'Shop not found.',
        HttpStatus.NOT_FOUND,
      );
    }

    const current = doc.data() as Omit<ShopRecord, 'id'>;
    this.assertShopMember(
      shopId,
      current.ownerId,
      user,
      'You do not have permission to edit this shop.',
    );

    if (dto.categoryId !== undefined && dto.categoryId !== current.categoryId) {
      await this.assertShopCategory(dto.categoryId);
    }
    if (dto.photographPath !== current.photographPath) {
      this.assertPhotoPathAllowed(dto.photographPath, user);
    }
    if (
      dto.mobileNumber !== undefined &&
      dto.mobileNumber !== current.mobileNumber
    ) {
      await this.assertMobileAvailable(dto.mobileNumber, undefined, shopId);
    }

    const updates: Record<string, unknown> = {
      updatedAt: new Date().toISOString(),
    };
    if (dto.ownerName !== undefined) updates.ownerName = dto.ownerName;
    if (dto.shopName !== undefined) {
      updates.shopName = dto.shopName;
      updates.shopNameNormalized = normalizeSearchText(dto.shopName);
    }
    if (dto.mobileNumber !== undefined) updates.mobileNumber = dto.mobileNumber;
    if (dto.email !== undefined) updates.email = dto.email;
    if (dto.categoryId !== undefined) updates.categoryId = dto.categoryId;
    if (dto.address !== undefined) updates.address = dto.address;
    if (dto.deliveryZone !== undefined) updates.deliveryZone = dto.deliveryZone;
    if (dto.photographPath !== undefined)
      updates.photographPath = dto.photographPath;
    if (dto.latitude !== undefined) updates.latitude = dto.latitude;
    if (dto.longitude !== undefined) updates.longitude = dto.longitude;

    const fields = changedFields(current, updates, [
      'updatedAt',
      'shopNameNormalized',
    ]);

    await docRef.update(updates);
    const updated = await docRef.get();
    const shop = {
      id: updated.id,
      ...(updated.data() as Omit<ShopRecord, 'id'>),
    };

    if (fields.length > 0) {
      await this.recordShopEvent(user, 'SHOP_UPDATED', shopId, shop.shopName, {
        fields,
      });
    }

    return shop;
  }

  async approve(shopId: string, admin: AuthUser): Promise<ShopRecord> {
    const docRef = this.collection.doc(shopId);
    const now = new Date().toISOString();

    const updated = await this.firebase.firestore.runTransaction(async (tx) => {
      const doc = await tx.get(docRef);
      if (!doc.exists) {
        throw new AppException(
          'SHOP_NOT_FOUND',
          'Shop not found.',
          HttpStatus.NOT_FOUND,
        );
      }
      const current = doc.data() as Omit<ShopRecord, 'id'>;
      if (current.approvalStatus === ShopApprovalStatus.APPROVED) {
        throw new AppException(
          'INVALID_STATE_TRANSITION',
          'Shop is already approved.',
          HttpStatus.CONFLICT,
        );
      }

      const deltas: Record<string, number> = { activeShops: 1 };
      if (current.approvalStatus === ShopApprovalStatus.PENDING) {
        deltas.pendingShops = -1;
      } else if (current.approvalStatus === ShopApprovalStatus.REJECTED) {
        deltas.rejectedShops = -1;
      }

      const changes = {
        approvalStatus: ShopApprovalStatus.APPROVED,
        isActive: true,
        rejectionReason: null,
        approvedBy: admin.uid,
        approvedAt: now,
        updatedAt: now,
      };
      tx.update(docRef, changes);
      this.dashboard.applyDeltaInTransaction(tx, deltas);

      return { id: doc.id, ...current, ...changes };
    });

    await this.recordShopEvent(
      admin,
      'SHOP_APPROVED',
      shopId,
      updated.shopName,
    );

    return updated;
  }

  async reject(
    shopId: string,
    admin: AuthUser,
    reason?: string,
  ): Promise<ShopRecord> {
    const docRef = this.collection.doc(shopId);
    const now = new Date().toISOString();

    const updated = await this.firebase.firestore.runTransaction(async (tx) => {
      const doc = await tx.get(docRef);
      if (!doc.exists) {
        throw new AppException(
          'SHOP_NOT_FOUND',
          'Shop not found.',
          HttpStatus.NOT_FOUND,
        );
      }
      const current = doc.data() as Omit<ShopRecord, 'id'>;
      if (current.approvalStatus === ShopApprovalStatus.REJECTED) {
        throw new AppException(
          'INVALID_STATE_TRANSITION',
          'Shop is already rejected.',
          HttpStatus.CONFLICT,
        );
      }

      const deltas: Record<string, number> = { rejectedShops: 1 };
      if (current.approvalStatus === ShopApprovalStatus.PENDING) {
        deltas.pendingShops = -1;
      } else if (
        current.approvalStatus === ShopApprovalStatus.APPROVED &&
        current.isActive
      ) {
        deltas.activeShops = -1;
      }

      const changes = {
        approvalStatus: ShopApprovalStatus.REJECTED,
        isActive: false,
        rejectionReason: reason ?? null,
        updatedAt: now,
      };
      tx.update(docRef, changes);
      this.dashboard.applyDeltaInTransaction(tx, deltas);

      return { id: doc.id, ...current, ...changes };
    });

    await this.recordShopEvent(
      admin,
      'SHOP_REJECTED',
      shopId,
      updated.shopName,
      reason ? { reason } : {},
    );

    return updated;
  }

  async setActive(
    shopId: string,
    admin: AuthUser,
    isActive: boolean,
  ): Promise<ShopRecord> {
    const docRef = this.collection.doc(shopId);
    const now = new Date().toISOString();

    const { shop, changed } = await this.firebase.firestore.runTransaction(
      async (tx) => {
        const doc = await tx.get(docRef);
        if (!doc.exists) {
          throw new AppException(
            'SHOP_NOT_FOUND',
            'Shop not found.',
            HttpStatus.NOT_FOUND,
          );
        }
        const current = doc.data() as Omit<ShopRecord, 'id'>;
        if (current.approvalStatus !== ShopApprovalStatus.APPROVED) {
          throw new AppException(
            'INVALID_STATE_TRANSITION',
            'Only approved shops can be activated or deactivated.',
            HttpStatus.CONFLICT,
          );
        }
        if (current.isActive === isActive) {
          return { shop: { id: doc.id, ...current }, changed: false };
        }

        const changes = { isActive, updatedAt: now };
        tx.update(docRef, changes);
        this.dashboard.applyDeltaInTransaction(tx, {
          activeShops: isActive ? 1 : -1,
        });

        return { shop: { id: doc.id, ...current, ...changes }, changed: true };
      },
    );

    if (changed) {
      await this.recordShopEvent(
        admin,
        isActive ? 'SHOP_ACTIVATED' : 'SHOP_DEACTIVATED',
        shopId,
        shop.shopName,
      );
    }

    return shop;
  }
}
