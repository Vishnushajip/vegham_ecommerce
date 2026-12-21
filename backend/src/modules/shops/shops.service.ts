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
  encodeCursor,
  normalizeSearchText,
} from '../../common/utils/helpers';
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

    const searchNormalized = query.search
      ? normalizeSearchText(query.search)
      : '';

    ref = ref
      .orderBy('createdAt', 'desc')
      .orderBy(FieldPath.documentId(), 'desc');

    const decoded = decodeCursor(query.cursor);
    if (decoded) {
      ref = ref.startAfter(decoded.createdAt, decoded.id);
    }

    const fetchSize = searchNormalized ? Math.min(limit * 3, 100) : limit + 1;
    const snapshot = await ref.limit(fetchSize).get();
    let docs = snapshot.docs.map((doc) => ({
      id: doc.id,
      ...(doc.data() as Omit<ShopRecord, 'id'>),
    }));

    if (searchNormalized) {
      docs = docs.filter(
        (shop) =>
          shop.shopNameNormalized.includes(searchNormalized) ||
          shop.ownerName.toLowerCase().includes(searchNormalized) ||
          shop.mobileNumber.includes(searchNormalized) ||
          shop.email.toLowerCase().includes(searchNormalized),
      );
    }

    const hasMore = searchNormalized
      ? docs.length > limit || snapshot.docs.length === fetchSize
      : docs.length > limit;
    const items = docs.slice(0, limit);
    const last = items[items.length - 1];
    const nextCursor =
      hasMore && last ? encodeCursor(last.createdAt, last.id) : null;

    return { items, nextCursor, hasMore };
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
    if (user.role !== UserRole.ADMIN && shop.ownerId !== user.uid) {
      throw new AppException(
        'FORBIDDEN',
        'You do not have access to this shop.',
        HttpStatus.FORBIDDEN,
      );
    }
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

    const categoryExists = await this.categories.exists(dto.categoryId);
    if (!categoryExists) {
      throw new AppException(
        'INVALID_CATEGORY',
        'Selected shop category does not exist.',
        HttpStatus.BAD_REQUEST,
      );
    }

    const existingOwnerShop = await this.collection
      .where('ownerId', '==', user.uid)
      .limit(1)
      .get();
    if (!existingOwnerShop.empty) {
      throw new AppException(
        'SHOP_ALREADY_EXISTS',
        'A shop is already registered for this account.',
        HttpStatus.CONFLICT,
      );
    }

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
      tx.set(shopRef, shopData);
      tx.update(userRef, { shopId: shopRef.id, updatedAt: now });
      this.dashboard.applyDeltaInTransaction(tx, {
        totalShops: 1,
        pendingShops: 1,
      });
    });

    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'SHOP_REGISTERED',
      targetType: 'SHOP',
      targetId: shopRef.id,
    });

    return { id: shopRef.id, ...shopData };
  }

  async createByAdmin(admin: AuthUser, dto: CreateShopDto): Promise<ShopRecord> {
    const categoryExists = await this.categories.exists(dto.categoryId);
    if (!categoryExists) {
      throw new AppException(
        'INVALID_CATEGORY',
        'Selected shop category does not exist.',
        HttpStatus.BAD_REQUEST,
      );
    }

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
      tx.set(shopRef, shopData);
      this.dashboard.applyDeltaInTransaction(tx, deltas);
    });

    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      action: 'SHOP_CREATED_BY_ADMIN',
      targetType: 'SHOP',
      targetId: shopRef.id,
    });

    return { id: shopRef.id, ...shopData };
  }

  async update(
    shopId: string,
    dto: UpdateShopDto,
    user: AuthUser,
  ): Promise<ShopRecord> {
    if (dto.categoryId) {
      const categoryExists = await this.categories.exists(dto.categoryId);
      if (!categoryExists) {
        throw new AppException(
          'INVALID_CATEGORY',
          'Selected shop category does not exist.',
          HttpStatus.BAD_REQUEST,
        );
      }
    }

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
    if (user.role !== UserRole.ADMIN && current.ownerId !== user.uid) {
      throw new AppException(
        'FORBIDDEN',
        'You do not have permission to edit this shop.',
        HttpStatus.FORBIDDEN,
      );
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

    await docRef.update(updates);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      action: 'SHOP_UPDATED',
      targetType: 'SHOP',
      targetId: shopId,
    });

    const updated = await docRef.get();
    return { id: updated.id, ...(updated.data() as Omit<ShopRecord, 'id'>) };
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

    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      action: 'SHOP_APPROVED',
      targetType: 'SHOP',
      targetId: shopId,
    });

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

    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      action: 'SHOP_REJECTED',
      targetType: 'SHOP',
      targetId: shopId,
      metadata: reason ? { reason } : {},
    });

    return updated;
  }

  async setActive(
    shopId: string,
    admin: AuthUser,
    isActive: boolean,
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
      if (current.approvalStatus !== ShopApprovalStatus.APPROVED) {
        throw new AppException(
          'INVALID_STATE_TRANSITION',
          'Only approved shops can be activated or deactivated.',
          HttpStatus.CONFLICT,
        );
      }
      if (current.isActive === isActive) {
        return { id: doc.id, ...current };
      }

      const changes = { isActive, updatedAt: now };
      tx.update(docRef, changes);
      this.dashboard.applyDeltaInTransaction(tx, {
        activeShops: isActive ? 1 : -1,
      });

      return { id: doc.id, ...current, ...changes };
    });

    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      action: isActive ? 'SHOP_ACTIVATED' : 'SHOP_DEACTIVATED',
      targetType: 'SHOP',
      targetId: shopId,
    });

    return updated;
  }
}
