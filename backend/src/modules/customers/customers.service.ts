import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  COLLECTIONS,
  DEFAULT_PAGE_LIMIT,
  MAX_PAGE_LIMIT,
  UserRole,
} from '../../common/constants/domain.constants';
import {
  AppException,
  clampPageLimit,
  decodeCursor,
  encodeCursor,
  fromMinorUnits,
  toMinorUnits,
} from '../../common/utils/helpers';
import { AuthUser, PaginatedResult } from '../../common/types/api.types';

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

export interface OrderResponse {
  id: string;
  orderNumber: string;
  shopId: string;
  customerId: string;
  itemsSummary: string;
  totalAmount: number;
  pointsEarned: number;
  status: string;
  createdAt: string;
}

export interface ShopAnalyticsResponse {
  totalSales: number;
  todaySales: number;
  totalOrders: number;
  totalCustomers: number;
  onlineCustomers: number;
  totalLoyaltyPoints: number;
  dailySales: Array<{ label: string; amount: number; orders: number }>;
}

@Injectable()
export class CustomersService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  private get customers() {
    return this.firebase.firestore.collection(COLLECTIONS.CUSTOMERS);
  }

  private get orders() {
    return this.firebase.firestore.collection(COLLECTIONS.ORDERS);
  }

  private resolveShopId(
    user: AuthUser,
    requiredPermission: 'customers' | 'dashboard',
    requestedShopId?: string,
  ): string {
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
      !user.allowedPages?.includes(requiredPermission) &&
      !user.allowedPages?.includes('dashboard')
    ) {
      throw new AppException(
        'FORBIDDEN',
        'Your assigned role does not permit viewing this data.',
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

  private toOrderResponse(
    id: string,
    data: Record<string, unknown>,
  ): OrderResponse {
    return {
      id,
      orderNumber: (data.orderNumber as string) ?? id,
      shopId: (data.shopId as string) ?? '',
      customerId: (data.customerId as string) ?? '',
      itemsSummary: (data.itemsSummary as string) ?? '',
      totalAmount: fromMinorUnits(Number(data.totalPaise ?? 0)),
      pointsEarned: Number(data.pointsEarned ?? 0),
      status: (data.status as string) ?? 'COMPLETED',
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
    const shopId = this.resolveShopId(user, 'customers', query.shopId);
    const limit = clampPageLimit(query.limit, DEFAULT_PAGE_LIMIT, MAX_PAGE_LIMIT);

    const snap = await this.customers.where('shopId', '==', shopId).get();
    let list = snap.docs.map((doc) =>
      this.toCustomerResponse(doc.id, doc.data() as Record<string, unknown>),
    );

    if (query.isOnline === 'true' || query.isOnline === 'false') {
      const wantOnline = query.isOnline === 'true';
      list = list.filter((c) => c.isOnline === wantOnline);
    }

    const q = query.search?.trim().toLowerCase() ?? '';
    if (q) {
      list = list.filter(
        (c) =>
          c.name.toLowerCase().includes(q) ||
          c.username.toLowerCase().includes(q) ||
          c.phone.toLowerCase().includes(q) ||
          c.email.toLowerCase().includes(q),
      );
    }

    list.sort((a, b) => b.createdAt.localeCompare(a.createdAt) || b.id.localeCompare(a.id));

    const decoded = decodeCursor(query.cursor);
    if (decoded) {
      list = list.filter(
        (c) =>
          c.createdAt < decoded.createdAt ||
          (c.createdAt === decoded.createdAt && c.id < decoded.id),
      );
    }

    const hasMore = list.length > limit;
    const items = list.slice(0, limit);
    const last = items[items.length - 1];
    const nextCursor =
      hasMore && last ? encodeCursor(last.createdAt, last.id) : null;

    return { items, nextCursor, hasMore };
  }

  async listCustomerOrders(
    user: AuthUser,
    customerId: string,
    query: { shopId?: string; cursor?: string; limit?: number },
  ): Promise<PaginatedResult<OrderResponse>> {
    const shopId = this.resolveShopId(user, 'customers', query.shopId);
    const limit = clampPageLimit(query.limit, 10, MAX_PAGE_LIMIT);

    const custDoc = await this.customers.doc(customerId).get();
    if (!custDoc.exists) {
      throw new AppException(
        'CUSTOMER_NOT_FOUND',
        'Customer not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const custData = custDoc.data() as Record<string, unknown>;
    if (custData.shopId !== shopId) {
      throw new AppException(
        'FORBIDDEN',
        'You do not have access to this customer.',
        HttpStatus.FORBIDDEN,
      );
    }

    const snap = await this.orders
      .where('shopId', '==', shopId)
      .where('customerId', '==', customerId)
      .get();

    let list = snap.docs
      .map((doc) =>
        this.toOrderResponse(doc.id, doc.data() as Record<string, unknown>),
      )
      .sort(
        (a, b) =>
          b.createdAt.localeCompare(a.createdAt) || b.id.localeCompare(a.id),
      );

    const decoded = decodeCursor(query.cursor);
    if (decoded) {
      list = list.filter(
        (o) =>
          o.createdAt < decoded.createdAt ||
          (o.createdAt === decoded.createdAt && o.id < decoded.id),
      );
    }

    const hasMore = list.length > limit;
    const items = list.slice(0, limit);
    const last = items[items.length - 1];
    const nextCursor =
      hasMore && last ? encodeCursor(last.createdAt, last.id) : null;

    return { items, nextCursor, hasMore };
  }

  async getAnalytics(
    user: AuthUser,
    requestedShopId?: string,
  ): Promise<ShopAnalyticsResponse> {
    const shopId = this.resolveShopId(user, 'dashboard', requestedShopId);

    const [customersSnap, ordersSnap] = await Promise.all([
      this.customers.where('shopId', '==', shopId).get(),
      this.orders.where('shopId', '==', shopId).get(),
    ]);

    let onlineCustomers = 0;
    let totalLoyaltyPoints = 0;
    for (const doc of customersSnap.docs) {
      const data = doc.data() as Record<string, unknown>;
      if (data.isOnline) onlineCustomers += 1;
      totalLoyaltyPoints += Number(data.loyaltyPoints ?? 0);
    }

    const now = new Date();
    const todayKey = now.toISOString().slice(0, 10);
    let totalPaise = 0;
    let todayPaise = 0;

    const dailyMap = new Map<string, { label: string; paise: number; orders: number }>();
    for (let i = 6; i >= 0; i--) {
      const d = new Date(now.getTime() - i * 86400000);
      const key = d.toISOString().slice(0, 10);
      const label = d.toLocaleDateString('en-US', { weekday: 'short' });
      dailyMap.set(key, { label, paise: 0, orders: 0 });
    }

    for (const doc of ordersSnap.docs) {
      const data = doc.data() as Record<string, unknown>;
      const paise = Number(data.totalPaise ?? 0);
      const createdAt = (data.createdAt as string) ?? '';
      const dayKey = createdAt.slice(0, 10);
      totalPaise += paise;
      if (dayKey === todayKey) {
        todayPaise += paise;
      }
      const bucket = dailyMap.get(dayKey);
      if (bucket) {
        bucket.paise += paise;
        bucket.orders += 1;
      }
    }

    return {
      totalSales: fromMinorUnits(totalPaise),
      todaySales: fromMinorUnits(todayPaise),
      totalOrders: ordersSnap.size,
      totalCustomers: customersSnap.size,
      onlineCustomers,
      totalLoyaltyPoints,
      dailySales: Array.from(dailyMap.values()).map((entry) => ({
        label: entry.label,
        amount: fromMinorUnits(entry.paise),
        orders: entry.orders,
      })),
    };
  }

  async seedDemoForShop(
    user: AuthUser,
    requestedShopId?: string,
  ): Promise<{ customersSeeded: number; ordersSeeded: number }> {
    const shopId = this.resolveShopId(user, 'customers', requestedShopId);
    const seedCustomers = [
      {
        id: `${shopId}-cust-anjali`,
        name: 'Anjali Nair',
        username: 'anjali.nair',
        phone: '+91 98470 11223',
        email: 'anjali.nair@example.com',
        isOnline: true,
        loyaltyPoints: 420,
        orders: [
          { id: 'ord-2401', daysAgo: 0, items: 'Kaima Biryani Rice (2 kg), Virgin Coconut Oil (1 L)', total: 577, pts: 58 },
          { id: 'ord-2392', daysAgo: 1, items: 'Milma Fresh Farm Milk (2 L), Nendran Bananas (1 kg)', total: 173, pts: 17 },
          { id: 'ord-2380', daysAgo: 2, items: 'Country Farm Tomatoes (2 kg), Matta Rice (2 kg)', total: 248, pts: 25 },
          { id: 'ord-2365', daysAgo: 3, items: 'Alphonso Mangoes (1 kg), Filter Coffee (1 pack)', total: 414, pts: 41 },
          { id: 'ord-2351', daysAgo: 4, items: 'Tellicherry Black Pepper, Turmeric & Chili Pack', total: 540, pts: 54 },
          { id: 'ord-2340', daysAgo: 5, items: 'Milma Fresh Farm Milk (3 L), Bananas (2 kg)', total: 292, pts: 29 },
          { id: 'ord-2329', daysAgo: 6, items: 'Kaima Biryani Rice (3 kg)', total: 417, pts: 42 },
        ],
      },
      {
        id: `${shopId}-cust-faisal`,
        name: 'Faisal Rahman',
        username: 'faisal.r',
        phone: '+91 97450 33445',
        email: 'faisal.rahman@example.com',
        isOnline: true,
        loyaltyPoints: 690,
        orders: [
          { id: 'ord-2402', daysAgo: 0, items: 'Black Pepper, Filter Coffee, Matta Rice', total: 686, pts: 69 },
          { id: 'ord-2391', daysAgo: 1, items: 'Alphonso Mangoes (3 kg), Coconut Oil (2 L)', total: 1165, pts: 117 },
          { id: 'ord-2378', daysAgo: 3, items: 'Kaima Biryani Rice (5 kg)', total: 695, pts: 70 },
          { id: 'ord-2362', daysAgo: 5, items: 'Milma Milk (4 L), Tomatoes (3 kg)', total: 330, pts: 33 },
        ],
      },
      {
        id: `${shopId}-cust-divya`,
        name: 'Divya Menon',
        username: 'divya.menon',
        phone: '+91 94471 55667',
        email: 'divya.menon@example.com',
        isOnline: false,
        loyaltyPoints: 185,
        orders: [
          { id: 'ord-2395', daysAgo: 1, items: 'Alphonso Mangoes (2 kg), Tomatoes (1 kg)', total: 416, pts: 42 },
          { id: 'ord-2370', daysAgo: 4, items: 'Filter Coffee (2 packs)', total: 450, pts: 45 },
        ],
      },
      {
        id: `${shopId}-cust-sreejith`,
        name: 'Sreejith Kumar',
        username: 'sreejith.k',
        phone: '+91 98952 77889',
        email: 'sreejith.kumar@example.com',
        isOnline: false,
        loyaltyPoints: 310,
        orders: [
          { id: 'ord-2398', daysAgo: 2, items: 'Turmeric & Chili Pack, Coconut Oil', total: 464, pts: 46 },
          { id: 'ord-2358', daysAgo: 6, items: 'Palakkadan Matta Rice (5 kg)', total: 430, pts: 43 },
        ],
      },
      {
        id: `${shopId}-cust-meera`,
        name: 'Meera Krishnan',
        username: 'meera.k',
        phone: '+91 96330 44112',
        email: 'meera.krishnan@example.com',
        isOnline: true,
        loyaltyPoints: 515,
        orders: [
          { id: 'ord-2403', daysAgo: 0, items: 'Nendran Bananas (3 kg), Milma Milk (2 L)', total: 303, pts: 30 },
          { id: 'ord-2385', daysAgo: 2, items: 'Virgin Coconut Oil (2 L), Black Pepper', total: 973, pts: 97 },
          { id: 'ord-2344', daysAgo: 5, items: 'Kaima Biryani Rice (2 kg), Mangoes (1 kg)', total: 467, pts: 47 },
        ],
      },
    ];

    const now = Date.now();
    const batch = this.firebase.firestore.batch();
    let ordersSeeded = 0;

    for (const c of seedCustomers) {
      const totalSpent = c.orders.reduce((s, o) => s + o.total, 0);
      batch.set(
        this.customers.doc(c.id),
        {
          shopId,
          name: c.name,
          username: c.username,
          phone: c.phone,
          email: c.email,
          isOnline: c.isOnline,
          loyaltyPoints: c.loyaltyPoints,
          totalSpentPaise: toMinorUnits(totalSpent),
          ordersCount: c.orders.length,
          lastActiveAt: new Date(
            now - (c.isOnline ? 120000 : 18 * 3600000),
          ).toISOString(),
          createdAt: new Date(now - 14 * 86400000).toISOString(),
        },
        { merge: true },
      );

      for (let i = 0; i < c.orders.length; i++) {
        const o = c.orders[i];
        batch.set(
          this.orders.doc(`${shopId}-${o.id}`),
          {
            shopId,
            customerId: c.id,
            orderNumber: o.id.toUpperCase(),
            itemsSummary: o.items,
            totalPaise: toMinorUnits(o.total),
            pointsEarned: o.pts,
            status: 'COMPLETED',
            createdAt: new Date(
              now - o.daysAgo * 86400000 - i * 3600000,
            ).toISOString(),
          },
          { merge: true },
        );
        ordersSeeded += 1;
      }
    }

    await batch.commit();
    return { customersSeeded: seedCustomers.length, ordersSeeded };
  }
}
