import { Injectable } from '@nestjs/common';
import { AggregateField, FieldPath } from 'firebase-admin/firestore';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  ANALYTICS_RANGE_DAYS,
  COLLECTIONS,
  DEFAULT_PAGE_LIMIT,
  MAX_PAGE_LIMIT,
  SHOP_UTC_OFFSET_MINUTES,
} from '../../common/constants/domain.constants';
import {
  clampPageLimit,
  decodeCursor,
  encodeCursor,
  fromMinorUnits,
} from '../../common/utils/helpers';
import { resolveShopScope } from '../../common/utils/shop-access';
import { AuthUser, PaginatedResult } from '../../common/types/api.types';

const DAY_MS = 86_400_000;
const MONTHS = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];
const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

export interface OrderItemResponse {
  name: string;
  quantity: number;
  unit: string;
  unitPrice: number;
  lineTotal: number;
}

export interface OrderResponse {
  id: string;
  orderNumber: string;
  shopId: string;
  customerId: string;
  customerName: string;
  items: OrderItemResponse[];
  itemsSummary: string;
  totalAmount: number;
  pointsEarned: number;
  paymentMethod: string;
  status: string;
  createdAt: string;
}

export interface ShopAnalyticsResponse {
  rangeDays: number;
  totalSales: number;
  totalOrders: number;
  todaySales: number;
  todayOrders: number;
  yesterdaySales: number;
  rangeSales: number;
  previousRangeSales: number;
  rangeOrders: number;
  averageOrderValue: number;
  totalCustomers: number;
  onlineCustomers: number;
  newCustomers: number;
  totalLoyaltyPoints: number;
  salesSeries: Array<{ label: string; amount: number; orders: number }>;
  topProducts: Array<{ name: string; quantity: number; revenue: number }>;
  paymentSplit: Array<{ method: string; amount: number; orders: number }>;
  topCustomers: Array<{
    id: string;
    name: string;
    totalSpent: number;
    ordersCount: number;
  }>;
}

@Injectable()
export class OrdersService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  private get orders() {
    return this.firebase.firestore.collection(COLLECTIONS.ORDERS);
  }

  private get customers() {
    return this.firebase.firestore.collection(COLLECTIONS.CUSTOMERS);
  }

  private dayKey(timestampMs: number): string {
    return new Date(timestampMs + SHOP_UTC_OFFSET_MINUTES * 60_000)
      .toISOString()
      .slice(0, 10);
  }

  private toResponse(id: string, data: Record<string, unknown>): OrderResponse {
    const rawItems = Array.isArray(data.items)
      ? (data.items as Array<Record<string, unknown>>)
      : [];
    return {
      id,
      orderNumber: (data.orderNumber as string) ?? id,
      shopId: (data.shopId as string) ?? '',
      customerId: (data.customerId as string) ?? '',
      customerName: (data.customerName as string) ?? '',
      items: rawItems.map((item) => ({
        name: (item.name as string) ?? '',
        quantity: Number(item.quantity ?? 0),
        unit: (item.unit as string) ?? '',
        unitPrice: fromMinorUnits(Number(item.unitPricePaise ?? 0)),
        lineTotal: fromMinorUnits(Number(item.linePaise ?? 0)),
      })),
      itemsSummary: (data.itemsSummary as string) ?? '',
      totalAmount: fromMinorUnits(Number(data.totalPaise ?? 0)),
      pointsEarned: Number(data.pointsEarned ?? 0),
      paymentMethod: (data.paymentMethod as string) ?? 'CASH',
      status: (data.status as string) ?? 'COMPLETED',
      createdAt: (data.createdAt as string) ?? '',
    };
  }

  async list(
    user: AuthUser,
    query: {
      shopId?: string;
      customerId?: string;
      orderNumber?: string;
      cursor?: string;
      limit?: number;
    },
  ): Promise<PaginatedResult<OrderResponse>> {
    const shopId = resolveShopScope(
      user,
      query.customerId ? ['orders', 'customers'] : ['orders'],
      query.shopId,
    );
    const limit = clampPageLimit(query.limit, DEFAULT_PAGE_LIMIT, MAX_PAGE_LIMIT);

    let ref: FirebaseFirestore.Query = this.orders.where(
      'shopId',
      '==',
      shopId,
    );
    const orderNumber = query.orderNumber?.trim().toUpperCase();
    if (orderNumber) {
      const snap = await ref.where('orderNumber', '==', orderNumber).get();
      return {
        items: snap.docs.map((doc) =>
          this.toResponse(doc.id, doc.data() as Record<string, unknown>),
        ),
        nextCursor: null,
        hasMore: false,
      };
    }
    if (query.customerId) {
      ref = ref.where('customerId', '==', query.customerId);
    }
    ref = ref
      .orderBy('createdAt', 'desc')
      .orderBy(FieldPath.documentId(), 'desc');
    const decoded = decodeCursor(query.cursor);
    if (decoded) {
      ref = ref.startAfter(decoded.createdAt, decoded.id);
    }

    const snap = await ref.limit(limit + 1).get();
    const rows = snap.docs.map((doc) =>
      this.toResponse(doc.id, doc.data() as Record<string, unknown>),
    );
    const hasMore = rows.length > limit;
    const items = rows.slice(0, limit);
    const last = items[items.length - 1];
    return {
      items,
      nextCursor: hasMore && last ? encodeCursor(last.createdAt, last.id) : null,
      hasMore,
    };
  }

  async getAnalytics(
    user: AuthUser,
    requestedShopId?: string,
    requestedDays?: number,
  ): Promise<ShopAnalyticsResponse> {
    const shopId = resolveShopScope(
      user,
      ['dashboard', 'analytics'],
      requestedShopId,
    );
    const rangeDays = (ANALYTICS_RANGE_DAYS as readonly number[]).includes(
      requestedDays ?? 0,
    )
      ? (requestedDays as number)
      : ANALYTICS_RANGE_DAYS[0];

    const nowMs = Date.now();
    const windowStartMs = nowMs - rangeDays * 2 * DAY_MS;
    const rangeStartKey = this.dayKey(nowMs - (rangeDays - 1) * DAY_MS);
    const todayKey = this.dayKey(nowMs);
    const yesterdayKey = this.dayKey(nowMs - DAY_MS);

    const shopOrders = this.orders.where('shopId', '==', shopId);
    const shopCustomers = this.customers.where('shopId', '==', shopId);

    const [windowSnap, allTimeAgg, customersSnap] = await Promise.all([
      shopOrders
        .where('createdAt', '>=', new Date(windowStartMs).toISOString())
        .get(),
      shopOrders
        .aggregate({
          totalPaise: AggregateField.sum('totalPaise'),
          count: AggregateField.count(),
        })
        .get(),
      shopCustomers.get(),
    ]);

    let onlineCustomers = 0;
    let newCustomers = 0;
    let totalLoyaltyPoints = 0;
    for (const doc of customersSnap.docs) {
      const data = doc.data() as Record<string, unknown>;
      if (data.isOnline) onlineCustomers += 1;
      totalLoyaltyPoints += Number(data.loyaltyPoints ?? 0);
      const createdAtMs = Date.parse((data.createdAt as string) ?? '');
      if (
        !Number.isNaN(createdAtMs) &&
        this.dayKey(createdAtMs) >= rangeStartKey
      ) {
        newCustomers += 1;
      }
    }

    const series = new Map<string, { label: string; paise: number; orders: number }>();
    for (let i = rangeDays - 1; i >= 0; i--) {
      const ts = nowMs - i * DAY_MS;
      const key = this.dayKey(ts);
      const local = new Date(ts + SHOP_UTC_OFFSET_MINUTES * 60_000);
      const label =
        rangeDays === 7
          ? WEEKDAYS[local.getUTCDay()]
          : `${local.getUTCDate()} ${MONTHS[local.getUTCMonth()]}`;
      series.set(key, { label, paise: 0, orders: 0 });
    }

    const products = new Map<string, { quantity: number; paise: number }>();
    const methods = new Map<string, { paise: number; orders: number }>();
    const buyers = new Map<
      string,
      { name: string; paise: number; orders: number }
    >();
    let rangePaise = 0;
    let rangeOrders = 0;
    let previousPaise = 0;
    let todayPaise = 0;
    let todayOrders = 0;
    let yesterdayPaise = 0;

    for (const doc of windowSnap.docs) {
      const data = doc.data() as Record<string, unknown>;
      const createdAt = (data.createdAt as string) ?? '';
      const paise = Number(data.totalPaise ?? 0);
      const key = this.dayKey(Date.parse(createdAt));

      if (key < rangeStartKey) {
        previousPaise += paise;
        continue;
      }

      rangePaise += paise;
      rangeOrders += 1;
      if (key === todayKey) {
        todayPaise += paise;
        todayOrders += 1;
      }
      if (key === yesterdayKey) yesterdayPaise += paise;

      const bucket = series.get(key);
      if (bucket) {
        bucket.paise += paise;
        bucket.orders += 1;
      }

      const method = (data.paymentMethod as string) ?? 'CASH';
      const methodEntry = methods.get(method) ?? { paise: 0, orders: 0 };
      methodEntry.paise += paise;
      methodEntry.orders += 1;
      methods.set(method, methodEntry);

      const customerId = (data.customerId as string) ?? '';
      if (customerId) {
        const buyer = buyers.get(customerId) ?? {
          name: (data.customerName as string) ?? 'Customer',
          paise: 0,
          orders: 0,
        };
        buyer.paise += paise;
        buyer.orders += 1;
        buyers.set(customerId, buyer);
      }

      const items = Array.isArray(data.items)
        ? (data.items as Array<Record<string, unknown>>)
        : [];
      for (const item of items) {
        const name = (item.name as string) ?? '';
        if (!name) continue;
        const entry = products.get(name) ?? { quantity: 0, paise: 0 };
        entry.quantity += Number(item.quantity ?? 0);
        entry.paise += Number(item.linePaise ?? 0);
        products.set(name, entry);
      }
    }

    const allTime = allTimeAgg.data();
    return {
      rangeDays,
      totalSales: fromMinorUnits(allTime.totalPaise ?? 0),
      totalOrders: allTime.count,
      todaySales: fromMinorUnits(todayPaise),
      todayOrders,
      yesterdaySales: fromMinorUnits(yesterdayPaise),
      rangeSales: fromMinorUnits(rangePaise),
      previousRangeSales: fromMinorUnits(previousPaise),
      rangeOrders,
      averageOrderValue: rangeOrders
        ? fromMinorUnits(Math.round(rangePaise / rangeOrders))
        : 0,
      totalCustomers: customersSnap.size,
      onlineCustomers,
      newCustomers,
      totalLoyaltyPoints,
      salesSeries: Array.from(series.values()).map((entry) => ({
        label: entry.label,
        amount: fromMinorUnits(entry.paise),
        orders: entry.orders,
      })),
      topProducts: Array.from(products.entries())
        .map(([name, entry]) => ({
          name,
          quantity: Number(entry.quantity.toFixed(2)),
          revenue: fromMinorUnits(entry.paise),
        }))
        .sort((a, b) => b.revenue - a.revenue)
        .slice(0, 6),
      paymentSplit: Array.from(methods.entries())
        .map(([method, entry]) => ({
          method,
          amount: fromMinorUnits(entry.paise),
          orders: entry.orders,
        }))
        .sort((a, b) => b.amount - a.amount),
      topCustomers: Array.from(buyers.entries())
        .map(([id, entry]) => ({
          id,
          name: entry.name,
          totalSpent: fromMinorUnits(entry.paise),
          ordersCount: entry.orders,
        }))
        .sort((a, b) => b.totalSpent - a.totalSpent)
        .slice(0, 5),
    };
  }
}
