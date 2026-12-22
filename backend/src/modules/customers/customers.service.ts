import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { FieldPath } from 'firebase-admin/firestore';
import {
  COLLECTIONS,
  DEFAULT_PAGE_LIMIT,
  MAX_PAGE_LIMIT,
} from '../../common/constants/domain.constants';
import {
  AppException,
  clampPageLimit,
  decodeCursor,
  encodeCursor,
  fromMinorUnits,
} from '../../common/utils/helpers';
import { resolveShopScope } from '../../common/utils/shop-access';
import { AuthUser, PaginatedResult } from '../../common/types/api.types';

const SEARCH_SCAN_LIMIT = 500;

export interface CustomerResponse {
  id: string;
  shopId: string;
  name: string;
  username: string;
  phone: string;
  email: string;
  isOnline: boolean;
  loyaltyPoints: number;
  totalSpent: number;
  ordersCount: number;
  lastActiveAt: string;
  createdAt: string;
}

@Injectable()
export class CustomersService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  private get customers() {
    return this.firebase.firestore.collection(COLLECTIONS.CUSTOMERS);
  }

  private toCustomerResponse(
    id: string,
    data: Record<string, unknown>,
  ): CustomerResponse {
    return {
      id,
      shopId: (data.shopId as string) ?? '',
      name: (data.name as string) ?? '',
      username: (data.username as string) ?? '',
      phone: (data.phone as string) ?? '',
      email: (data.email as string) ?? '',
      isOnline: Boolean(data.isOnline),
      loyaltyPoints: Number(data.loyaltyPoints ?? 0),
      totalSpent: fromMinorUnits(Number(data.totalSpentPaise ?? 0)),
      ordersCount: Number(data.ordersCount ?? 0),
      lastActiveAt: (data.lastActiveAt as string) ?? '',
      createdAt: (data.createdAt as string) ?? '',
    };
  }

  async list(
    user: AuthUser,
    query: {
      shopId?: string;
      search?: string;
      isOnline?: string;
      cursor?: string;
      limit?: number;
    },
  ): Promise<PaginatedResult<CustomerResponse>> {
    const shopId = resolveShopScope(user, ['customers'], query.shopId);
    const limit = clampPageLimit(query.limit, DEFAULT_PAGE_LIMIT, MAX_PAGE_LIMIT);
    const onlineFilter =
      query.isOnline === 'true' || query.isOnline === 'false'
        ? query.isOnline === 'true'
        : null;
    const search = query.search?.trim().toLowerCase() ?? '';
    const decoded = decodeCursor(query.cursor);

    let ref: FirebaseFirestore.Query = this.customers.where(
      'shopId',
      '==',
      shopId,
    );
    if (onlineFilter !== null) {
      ref = ref.where('isOnline', '==', onlineFilter);
    }
    ref = ref
      .orderBy('createdAt', 'desc')
      .orderBy(FieldPath.documentId(), 'desc');
    if (decoded) {
      ref = ref.startAfter(decoded.createdAt, decoded.id);
    }

    if (!search) {
      const snap = await ref.limit(limit + 1).get();
      const rows = snap.docs.map((doc) =>
        this.toCustomerResponse(doc.id, doc.data() as Record<string, unknown>),
      );
      return this.paginate(rows, limit);
    }

    const snap = await ref.limit(SEARCH_SCAN_LIMIT).get();
    const matches = snap.docs
      .map((doc) =>
        this.toCustomerResponse(doc.id, doc.data() as Record<string, unknown>),
      )
      .filter(
        (c) =>
          c.name.toLowerCase().includes(search) ||
          c.username.toLowerCase().includes(search) ||
          c.phone.toLowerCase().includes(search) ||
          c.email.toLowerCase().includes(search),
      );
    return this.paginate(matches, limit);
  }

  private paginate(
    rows: CustomerResponse[],
    limit: number,
  ): PaginatedResult<CustomerResponse> {
    const hasMore = rows.length > limit;
    const items = rows.slice(0, limit);
    const last = items[items.length - 1];
    const nextCursor =
      hasMore && last ? encodeCursor(last.createdAt, last.id) : null;
    return { items, nextCursor, hasMore };
  }

  async getById(
    user: AuthUser,
    customerId: string,
    requestedShopId?: string,
  ): Promise<CustomerResponse> {
    const shopId = resolveShopScope(user, ['customers'], requestedShopId);
    const doc = await this.customers.doc(customerId).get();
    if (!doc.exists) {
      throw new AppException(
        'CUSTOMER_NOT_FOUND',
        'Customer not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const data = doc.data() as Record<string, unknown>;
    if (data.shopId !== shopId) {
      throw new AppException(
        'FORBIDDEN',
        'You do not have access to this customer.',
        HttpStatus.FORBIDDEN,
      );
    }
    return this.toCustomerResponse(doc.id, data);
  }
}
