import { HttpStatus, Injectable } from '@nestjs/common';
import { FieldPath } from 'firebase-admin/firestore';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { StorageService } from '../../infrastructure/storage/storage.service';
import {
  COLLECTIONS,
  DEFAULT_PAGE_LIMIT,
  MAX_PAGE_LIMIT,
  ProductUnit,
  ShopApprovalStatus,
  UserRole,
} from '../../common/constants/domain.constants';
import {
  AppException,
  clampPageLimit,
  decodeCursor,
  fromMinorUnits,
  normalizeSearchText,
  toMinorUnits,
} from '../../common/utils/helpers';
import {
  changedFields,
  isImagePathOwnedBy,
  matchesSearchTerm,
} from '../../common/utils/business-rules';
import { scanPage } from '../../common/utils/paged-scan';
import { AuthUser, PaginatedResult } from '../../common/types/api.types';
import { CreateProductDto, UpdateProductDto } from './dto/product.dto';
import { DashboardService } from '../dashboard/dashboard.service';
import { CategoriesService } from '../categories/categories.service';
import { AuditService } from '../audit/audit.service';

export interface ProductDocument {
  shopId: string;
  name: string;
  nameNormalized: string;
  categoryId: string;
  imagePath: string | null;
  sellingPricePaise: number;
  offerPricePaise: number | null;
  unit: ProductUnit;
  availableQuantity: number;
  description: string;
  isAvailable: boolean;
  isDeleted: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface ProductResponse {
  id: string;
  shopId: string;
  name: string;
  categoryId: string;
  imagePath: string | null;
  sellingPrice: number;
  offerPrice: number | null;
  unit: ProductUnit;
  availableQuantity: number;
  description: string;
  isAvailable: boolean;
  createdAt: string;
  updatedAt: string;
}

export interface ProductFilterQuery {
  shopId?: string;
  categoryId?: string;
  isAvailable?: string;
  search?: string;
  cursor?: string;
  limit?: number;
}

@Injectable()
export class ProductsService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly storage: StorageService,
    private readonly dashboard: DashboardService,
    private readonly categories: CategoriesService,
    private readonly audit: AuditService,
  ) {}

  private get collection() {
    return this.firebase.firestore.collection(COLLECTIONS.PRODUCTS);
  }

  private toResponse(id: string, doc: ProductDocument): ProductResponse {
    return {
      id,
      shopId: doc.shopId,
      name: doc.name,
      categoryId: doc.categoryId,
      imagePath: doc.imagePath ?? null,
      sellingPrice: fromMinorUnits(doc.sellingPricePaise),
      offerPrice:
        doc.offerPricePaise !== null && doc.offerPricePaise !== undefined
          ? fromMinorUnits(doc.offerPricePaise)
          : null,
      unit: doc.unit,
      availableQuantity: doc.availableQuantity,
      description: doc.description,
      isAvailable: doc.availableQuantity > 0 && doc.isAvailable,
      createdAt: doc.createdAt,
      updatedAt: doc.updatedAt,
    };
  }

  private async resolveShopForMutation(
    user: AuthUser,
    requestedShopId?: string,
  ): Promise<string> {
    if (user.role === UserRole.ADMIN) {
      if (!requestedShopId) {
        throw new AppException(
          'SHOP_ID_REQUIRED',
          'Shop ID is required.',
          HttpStatus.BAD_REQUEST,
        );
      }
      const shopDoc = await this.firebase.firestore
        .collection(COLLECTIONS.SHOPS)
        .doc(requestedShopId)
        .get();
      if (!shopDoc.exists) {
        throw new AppException(
          'SHOP_NOT_FOUND',
          'Shop not found.',
          HttpStatus.NOT_FOUND,
        );
      }
      return shopDoc.id;
    }

    if (!user.shopId) {
      throw new AppException(
        'SHOP_NOT_REGISTERED',
        'Please register your shop first.',
        HttpStatus.FORBIDDEN,
      );
    }

    if (requestedShopId && requestedShopId !== user.shopId) {
      throw new AppException(
        'FORBIDDEN',
        'You can only manage products for your own shop.',
        HttpStatus.FORBIDDEN,
      );
    }

    const shopDoc = await this.firebase.firestore
      .collection(COLLECTIONS.SHOPS)
      .doc(user.shopId)
      .get();

    if (!shopDoc.exists) {
      throw new AppException(
        'SHOP_NOT_FOUND',
        'Shop not found.',
        HttpStatus.NOT_FOUND,
      );
    }

    const shop = shopDoc.data() as {
      ownerId: string;
      approvalStatus: ShopApprovalStatus;
      isActive: boolean;
    };

    if (user.role === UserRole.SHOP_OWNER && shop.ownerId !== user.uid) {
      throw new AppException(
        'FORBIDDEN',
        'You do not own this shop.',
        HttpStatus.FORBIDDEN,
      );
    }

    if (shop.approvalStatus === ShopApprovalStatus.PENDING) {
      throw new AppException(
        'SHOP_PENDING_APPROVAL',
        'Your shop is pending admin approval. Product management is restricted.',
        HttpStatus.FORBIDDEN,
      );
    }

    if (shop.approvalStatus === ShopApprovalStatus.REJECTED) {
      throw new AppException(
        'SHOP_REJECTED',
        'Your shop registration was rejected. Product management is restricted.',
        HttpStatus.FORBIDDEN,
      );
    }

    if (!shop.isActive) {
      throw new AppException(
        'SHOP_INACTIVE',
        'Your shop is currently deactivated. Contact admin to reactivate.',
        HttpStatus.FORBIDDEN,
      );
    }

    return shopDoc.id;
  }

  private validatePricing(
    sellingPrice: number,
    offerPrice: number | null | undefined,
  ): { sellingPricePaise: number; offerPricePaise: number | null } {
    if (sellingPrice <= 0) {
      throw new AppException(
        'INVALID_PRICE',
        'Selling price must be greater than zero.',
        HttpStatus.BAD_REQUEST,
      );
    }
    if (offerPrice !== null && offerPrice !== undefined) {
      if (offerPrice <= 0 || offerPrice > sellingPrice) {
        throw new AppException(
          'INVALID_OFFER_PRICE',
          'Offer price must be greater than zero and cannot exceed the selling price.',
          HttpStatus.BAD_REQUEST,
        );
      }
      return {
        sellingPricePaise: toMinorUnits(sellingPrice),
        offerPricePaise: toMinorUnits(offerPrice),
      };
    }
    return {
      sellingPricePaise: toMinorUnits(sellingPrice),
      offerPricePaise: null,
    };
  }

  private async assertProductCategory(categoryId: string): Promise<void> {
    if (!(await this.categories.exists(categoryId, 'PRODUCT'))) {
      throw new AppException(
        'INVALID_CATEGORY',
        'Selected product category does not exist.',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  private assertImagePathAllowed(
    imagePath: string | null | undefined,
    shopId: string,
    user: AuthUser,
  ): void {
    if (
      imagePath &&
      user.role !== UserRole.ADMIN &&
      !isImagePathOwnedBy(imagePath, 'products', shopId)
    ) {
      throw new AppException(
        'INVALID_IMAGE_PATH',
        'The product image must be uploaded for this shop.',
        HttpStatus.BAD_REQUEST,
      );
    }
  }

  private duplicateQuery(
    shopId: string,
    nameNormalized: string,
    unit: ProductUnit,
  ): FirebaseFirestore.Query {
    return this.collection
      .where('shopId', '==', shopId)
      .where('nameNormalized', '==', nameNormalized)
      .where('unit', '==', unit)
      .where('isDeleted', '==', false)
      .limit(2);
  }

  private duplicateProductError(): AppException {
    return new AppException(
      'DUPLICATE_PRODUCT',
      'A product with this name and unit already exists in your shop.',
      HttpStatus.CONFLICT,
    );
  }

  async list(
    query: ProductFilterQuery,
    user: AuthUser,
  ): Promise<PaginatedResult<ProductResponse>> {
    const limit = clampPageLimit(query.limit, DEFAULT_PAGE_LIMIT, MAX_PAGE_LIMIT);
    let shopIdFilter = query.shopId;

    if (user.role !== UserRole.ADMIN) {
      if (
        user.role === UserRole.SHOP_STAFF &&
        !user.allowedPages?.includes('products') &&
        !user.allowedPages?.includes('dashboard')
      ) {
        throw new AppException(
          'FORBIDDEN',
          'Your assigned role does not permit viewing products.',
          HttpStatus.FORBIDDEN,
        );
      }
      if (!user.shopId) {
        return { items: [], nextCursor: null, hasMore: false };
      }
      if (shopIdFilter && shopIdFilter !== user.shopId) {
        throw new AppException(
          'FORBIDDEN',
          'You cannot view products of another shop.',
          HttpStatus.FORBIDDEN,
        );
      }
      shopIdFilter = user.shopId;
    }

    let ref: FirebaseFirestore.Query = this.collection.where(
      'isDeleted',
      '==',
      false,
    );

    if (shopIdFilter) {
      ref = ref.where('shopId', '==', shopIdFilter);
    }
    if (query.categoryId) {
      ref = ref.where('categoryId', '==', query.categoryId);
    }
    if (query.isAvailable === 'true' || query.isAvailable === 'false') {
      ref = ref.where('isAvailable', '==', query.isAvailable === 'true');
    }

    const term = query.search ? normalizeSearchText(query.search) : '';

    ref = ref
      .orderBy('createdAt', 'desc')
      .orderBy(FieldPath.documentId(), 'desc');

    return scanPage<ProductResponse>({
      query: ref,
      startAfter: decodeCursor(query.cursor),
      limit,
      toEntry: (doc) => {
        const data = doc.data() as ProductDocument;
        return {
          id: doc.id,
          createdAt: data.createdAt,
          value: this.toResponse(doc.id, data),
        };
      },
      matches: term
        ? (product) =>
            matchesSearchTerm(term, [product.name, product.description])
        : undefined,
    });
  }

  async getById(productId: string, user: AuthUser): Promise<ProductResponse> {
    const doc = await this.collection.doc(productId).get();
    if (!doc.exists) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const data = doc.data() as ProductDocument;
    if (data.isDeleted) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    if (user.role !== UserRole.ADMIN && data.shopId !== user.shopId) {
      throw new AppException(
        'FORBIDDEN',
        'You do not have access to this product.',
        HttpStatus.FORBIDDEN,
      );
    }
    return this.toResponse(doc.id, data);
  }

  async create(
    dto: CreateProductDto,
    user: AuthUser,
  ): Promise<ProductResponse> {
    const shopId = await this.resolveShopForMutation(user, dto.shopId);
    await this.assertProductCategory(dto.categoryId);
    this.assertImagePathAllowed(dto.imagePath, shopId, user);

    const { sellingPricePaise, offerPricePaise } = this.validatePricing(
      dto.sellingPrice,
      dto.offerPrice,
    );

    const now = new Date().toISOString();
    const productRef = this.collection.doc();
    const isAvailable =
      dto.availableQuantity > 0 ? (dto.isAvailable ?? true) : false;

    const productDoc: ProductDocument = {
      shopId,
      name: dto.name,
      nameNormalized: normalizeSearchText(dto.name),
      categoryId: dto.categoryId,
      imagePath: dto.imagePath ?? null,
      sellingPricePaise,
      offerPricePaise,
      unit: dto.unit,
      availableQuantity: dto.availableQuantity,
      description: dto.description,
      isAvailable,
      isDeleted: false,
      createdAt: now,
      updatedAt: now,
    };

    await this.firebase.firestore.runTransaction(async (tx) => {
      const duplicates = await tx.get(
        this.duplicateQuery(shopId, productDoc.nameNormalized, productDoc.unit),
      );
      if (!duplicates.empty) {
        throw this.duplicateProductError();
      }
      tx.set(productRef, productDoc);
      this.dashboard.applyDeltaInTransaction(tx, { totalProducts: 1 });
    });

    await this.recordProductEvent(
      user,
      'PRODUCT_CREATED',
      productRef.id,
      productDoc,
    );

    return this.toResponse(productRef.id, productDoc);
  }

  private recordProductEvent(
    actor: AuthUser,
    action: string,
    productId: string,
    product: Pick<ProductDocument, 'shopId' | 'name'>,
    metadata?: Record<string, unknown>,
  ): Promise<void> {
    return this.audit.record({
      actorId: actor.uid,
      actorRole: actor.role,
      actorName: actor.name,
      action,
      targetType: 'PRODUCT',
      targetId: productId,
      targetName: product.name,
      shopId: product.shopId,
      metadata,
    });
  }

  async update(
    productId: string,
    dto: UpdateProductDto,
    user: AuthUser,
  ): Promise<ProductResponse> {
    const docRef = this.collection.doc(productId);
    const doc = await docRef.get();
    if (!doc.exists) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }

    const current = doc.data() as ProductDocument;
    if (current.isDeleted) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }

    await this.resolveShopForMutation(user, current.shopId);

    if (dto.categoryId !== undefined && dto.categoryId !== current.categoryId) {
      await this.assertProductCategory(dto.categoryId);
    }
    if (dto.imagePath !== current.imagePath) {
      this.assertImagePathAllowed(dto.imagePath, current.shopId, user);
    }

    const nextName =
      dto.name !== undefined ? normalizeSearchText(dto.name) : current.nameNormalized;
    const nextUnit = dto.unit ?? current.unit;
    if (nextName !== current.nameNormalized || nextUnit !== current.unit) {
      const duplicates = await this.duplicateQuery(
        current.shopId,
        nextName,
        nextUnit,
      ).get();
      if (duplicates.docs.some((entry) => entry.id !== productId)) {
        throw this.duplicateProductError();
      }
    }

    const nextSellingPrice =
      dto.sellingPrice !== undefined
        ? dto.sellingPrice
        : fromMinorUnits(current.sellingPricePaise);
    const nextOfferPrice =
      dto.offerPrice !== undefined
        ? dto.offerPrice
        : current.offerPricePaise
          ? fromMinorUnits(current.offerPricePaise)
          : null;

    const { sellingPricePaise, offerPricePaise } = this.validatePricing(
      nextSellingPrice,
      nextOfferPrice,
    );

    const nextQuantity =
      dto.availableQuantity !== undefined
        ? dto.availableQuantity
        : current.availableQuantity;
    const nextAvailable =
      nextQuantity > 0 ? (dto.isAvailable ?? current.isAvailable) : false;

    const oldImagePath = current.imagePath;
    const updates: Partial<ProductDocument> = {
      sellingPricePaise,
      offerPricePaise,
      availableQuantity: nextQuantity,
      isAvailable: nextAvailable,
      updatedAt: new Date().toISOString(),
    };

    if (dto.name !== undefined) {
      updates.name = dto.name;
      updates.nameNormalized = normalizeSearchText(dto.name);
    }
    if (dto.categoryId !== undefined) updates.categoryId = dto.categoryId;
    if (dto.imagePath !== undefined) updates.imagePath = dto.imagePath;
    if (dto.unit !== undefined) updates.unit = dto.unit;
    if (dto.description !== undefined) updates.description = dto.description;

    const fields = changedFields(current, updates, [
      'updatedAt',
      'nameNormalized',
    ]);

    await docRef.update(updates);

    if (
      dto.imagePath !== undefined &&
      oldImagePath &&
      oldImagePath !== dto.imagePath
    ) {
      await this.storage.deleteFile(oldImagePath);
    }

    const next = { ...current, ...updates };
    if (fields.length > 0) {
      await this.recordProductEvent(user, 'PRODUCT_UPDATED', doc.id, next, {
        fields,
      });
    }

    return this.toResponse(doc.id, next);
  }

  async setAvailability(
    productId: string,
    isAvailable: boolean,
    user: AuthUser,
  ): Promise<ProductResponse> {
    const docRef = this.collection.doc(productId);
    const doc = await docRef.get();
    if (!doc.exists) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const current = doc.data() as ProductDocument;
    if (current.isDeleted) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }

    await this.resolveShopForMutation(user, current.shopId);

    if (isAvailable && current.availableQuantity <= 0) {
      throw new AppException(
        'OUT_OF_STOCK',
        'Cannot mark a product with zero quantity as available.',
        HttpStatus.CONFLICT,
      );
    }

    const updatedAt = new Date().toISOString();
    await docRef.update({ isAvailable, updatedAt });
    if (current.isAvailable !== isAvailable) {
      await this.recordProductEvent(
        user,
        isAvailable ? 'PRODUCT_MARKED_AVAILABLE' : 'PRODUCT_MARKED_UNAVAILABLE',
        doc.id,
        current,
      );
    }
    return this.toResponse(doc.id, { ...current, isAvailable, updatedAt });
  }

  async remove(productId: string, user: AuthUser): Promise<{ deleted: boolean }> {
    const docRef = this.collection.doc(productId);
    const existing = await docRef.get();
    if (!existing.exists) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const existingData = existing.data() as ProductDocument;
    if (existingData.isDeleted) {
      throw new AppException(
        'PRODUCT_NOT_FOUND',
        'Product not found.',
        HttpStatus.NOT_FOUND,
      );
    }

    await this.resolveShopForMutation(user, existingData.shopId);

    const imageToDelete = existingData.imagePath;

    await this.firebase.firestore.runTransaction(async (tx) => {
      const doc = await tx.get(docRef);
      if (!doc.exists) {
        throw new AppException(
          'PRODUCT_NOT_FOUND',
          'Product not found.',
          HttpStatus.NOT_FOUND,
        );
      }
      const current = doc.data() as ProductDocument;
      if (current.isDeleted) {
        throw new AppException(
          'PRODUCT_NOT_FOUND',
          'Product not found.',
          HttpStatus.NOT_FOUND,
        );
      }

      tx.update(docRef, {
        isDeleted: true,
        isAvailable: false,
        updatedAt: new Date().toISOString(),
      });
      this.dashboard.applyDeltaInTransaction(tx, { totalProducts: -1 });
    });

    if (imageToDelete) {
      await this.storage.deleteFile(imageToDelete);
    }

    await this.recordProductEvent(
      user,
      'PRODUCT_DELETED',
      productId,
      existingData,
    );

    return { deleted: true };
  }
}
