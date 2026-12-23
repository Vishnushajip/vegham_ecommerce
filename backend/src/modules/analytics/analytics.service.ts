import { Injectable } from '@nestjs/common';
import { AggregateField, FieldPath } from 'firebase-admin/firestore';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { TtlCacheService } from '../../infrastructure/cache/ttl-cache.service';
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
import { PaginatedResult } from '../../common/types/api.types';
import { PlatformCustomersQuery } from './dto/analytics.dto';

const DAY_MS = 86_400_000;
const CACHE_TTL_MS = 60_000;
const SHOP_INDEX_TTL_MS = 60_000;
const MAX_SHOPS = 500;
const SEARCH_SCAN_LIMIT = 500;
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const WEEKDAYS = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

interface ShopSummary {
  id: string;
  shopName: string;
  ownerName: string;
  deliveryZone: string;
  photographPath: string | null;
  approvalStatus: string;
  isActive: boolean;
}

export interface PlatformShopSales {
  shopId: string;
  shopName: string;
  ownerName: string;
  deliveryZone: string;
  photographPath: string | null;
  approvalStatus: string;
  isActive: boolean;
  totalSales: number;
  totalOrders: number;
  customers: number;
  rangeSales: number;
  rangeOrders: number;
}

export interface PlatformAnalyticsResponse {
  rangeDays: number;
  generatedAt: string;
  totalSales: number;
  totalOrders: number;
  totalCustomers: number;
  totalShops: number;
  activeShops: number;
  rangeSales: number;
  rangeOrders: number;
  previousRangeSales: number;
  averageOrderValue: number;
  newCustomers: number;
  salesSeries: Array<{ label: string; amount: number; orders: number }>;
  shops: PlatformShopSales[];
  topShopBySales: { shopId: string; shopName: string; amount: number } | null;
  topShopByCustomers: { shopId: string; shopName: string; customers: number } | null;
}

export interface PlatformSummaryResponse {
  totalSales: number;
  totalOrders: number;
  totalCustomers: number;
  rangeDays: number;
  rangeSales: number;
  previousRangeSales: number;
  topShops: Array<{
    shopId: string;
    shopName: string;
    totalSales: number;
    customers: number;
  }>;
}

export interface PlatformCustomerResponse {
  id: string;
  shopId: string;
  shopName: string;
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
export class AnalyticsService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly cache: TtlCacheService,
  ) {}

  private get db() {
    return this.firebase.firestore;
  }

  private dayKey(timestampMs: number): string {
    return new Date(timestampMs + SHOP_UTC_OFFSET_MINUTES * 60_000)
      .toISOString()
      .slice(0, 10);
  }

  resolveRange(days?: number): number {
    return (ANALYTICS_RANGE_DAYS as readonly number[]).includes(days ?? 0)
      ? (days as number)
      : ANALYTICS_RANGE_DAYS[0];
  }

  private async loadShops(): Promise<ShopSummary[]> {
    const cached = this.cache.get<ShopSummary[]>('analytics:shops');
    if (cached) return cached;
    const snap = await this.db
      .collection(COLLECTIONS.SHOPS)
      .select('shopName', 'ownerName', 'deliveryZone', 'photographPath', 'approvalStatus', 'isActive')
      .limit(MAX_SHOPS)
      .get();
    const shops = snap.docs.map((doc) => {
      const data = doc.data() as Record<string, unknown>;
      return {
        id: doc.id,
        shopName: (data.shopName as string) ?? '',
        ownerName: (data.ownerName as string) ?? '',
        deliveryZone: (data.deliveryZone as string) ?? '',
        photographPath: (data.photographPath as string | null) ?? null,
        approvalStatus: (data.approvalStatus as string) ?? 'PENDING',
        isActive: data.isActive === true,
      };
    });
    this.cache.set('analytics:shops', shops, SHOP_INDEX_TTL_MS);
    return shops;
  }

  async platform(requestedDays?: number): Promise<PlatformAnalyticsResponse> {
    const rangeDays = this.resolveRange(requestedDays);
    const cacheKey = `analytics:platform:${rangeDays}`;
    const cached = this.cache.get<PlatformAnalyticsResponse>(cacheKey);
    if (cached) return cached;

    const nowMs = Date.now();
    const windowStartMs = nowMs - rangeDays * 2 * DAY_MS;
    const rangeStartKey = this.dayKey(nowMs - (rangeDays - 1) * DAY_MS);
    const rangeStartIso = new Date(nowMs - (rangeDays - 1) * DAY_MS).toISOString();
    const orders = this.db.collection(COLLECTIONS.ORDERS);
    const customers = this.db.collection(COLLECTIONS.CUSTOMERS);

    const shops = await this.loadShops();
    const [perShop, windowSnap, newCustomersAgg] = await Promise.all([
      Promise.all(
        shops.map(async (shop) => {
          const [orderAgg, customerAgg] = await Promise.all([
            orders
              .where('shopId', '==', shop.id)
              .aggregate({
                totalPaise: AggregateField.sum('totalPaise'),
                count: AggregateField.count(),
              })
              .get(),
            customers.where('shopId', '==', shop.id).count().get(),
          ]);
          const totals = orderAgg.data();
          return {
            shop,
            totalPaise: Number(totals.totalPaise ?? 0),
            totalOrders: totals.count,
            customers: customerAgg.data().count,
          };
        }),
      ),
      orders
        .where('createdAt', '>=', new Date(windowStartMs).toISOString())
        .select('shopId', 'totalPaise', 'createdAt')
        .get(),
      customers.where('createdAt', '>=', rangeStartIso).count().get(),
    ]);

    const series = new Map<string, { label: string; paise: number; orders: number }>();
    for (let i = rangeDays - 1; i >= 0; i--) {
      const ts = nowMs - i * DAY_MS;
      const local = new Date(ts + SHOP_UTC_OFFSET_MINUTES * 60_000);
      series.set(this.dayKey(ts), {
        label:
          rangeDays === 7
            ? WEEKDAYS[local.getUTCDay()]
            : `${local.getUTCDate()} ${MONTHS[local.getUTCMonth()]}`,
        paise: 0,
        orders: 0,
      });
    }

    const knownShops = new Set(shops.map((shop) => shop.id));
    const rangeByShop = new Map<string, { paise: number; orders: number }>();
    let rangePaise = 0;
    let rangeOrders = 0;
    let previousPaise = 0;
    for (const doc of windowSnap.docs) {
      const data = doc.data() as Record<string, unknown>;
      const shopId = (data.shopId as string) ?? '';
      if (!knownShops.has(shopId)) continue;
      const paise = Number(data.totalPaise ?? 0);
      const key = this.dayKey(Date.parse((data.createdAt as string) ?? ''));
      if (key < rangeStartKey) {
        previousPaise += paise;
        continue;
      }
      rangePaise += paise;
      rangeOrders += 1;
      const bucket = series.get(key);
      if (bucket) {
        bucket.paise += paise;
        bucket.orders += 1;
      }
      const entry = rangeByShop.get(shopId) ?? { paise: 0, orders: 0 };
      entry.paise += paise;
      entry.orders += 1;
      rangeByShop.set(shopId, entry);
    }

    const shopRows: PlatformShopSales[] = perShop
      .map(({ shop, totalPaise, totalOrders, customers: customerCount }) => {
        const range = rangeByShop.get(shop.id) ?? { paise: 0, orders: 0 };
        return {
          shopId: shop.id,
          shopName: shop.shopName,
          ownerName: shop.ownerName,
          deliveryZone: shop.deliveryZone,
          photographPath: shop.photographPath,
          approvalStatus: shop.approvalStatus,
          isActive: shop.isActive,
          totalSales: fromMinorUnits(totalPaise),
          totalOrders,
          customers: customerCount,
          rangeSales: fromMinorUnits(range.paise),
          rangeOrders: range.orders,
        };
      })
      .sort((a, b) => b.totalSales - a.totalSales || a.shopName.localeCompare(b.shopName));

    const totalPaise = perShop.reduce((sum, row) => sum + row.totalPaise, 0);
    const topSales = shopRows.find((row) => row.totalSales > 0) ?? null;
    const topCustomers = [...shopRows]
      .filter((row) => row.customers > 0)
      .sort((a, b) => b.customers - a.customers || b.totalSales - a.totalSales)[0];

    const response: PlatformAnalyticsResponse = {
      rangeDays,
      generatedAt: new Date(nowMs).toISOString(),
      totalSales: fromMinorUnits(totalPaise),
      totalOrders: perShop.reduce((sum, row) => sum + row.totalOrders, 0),
      totalCustomers: perShop.reduce((sum, row) => sum + row.customers, 0),
      totalShops: shops.length,
      activeShops: shops.filter((shop) => shop.isActive && shop.approvalStatus === 'APPROVED').length,
      rangeSales: fromMinorUnits(rangePaise),
      rangeOrders,
      previousRangeSales: fromMinorUnits(previousPaise),
      averageOrderValue: rangeOrders ? fromMinorUnits(Math.round(rangePaise / rangeOrders)) : 0,
      newCustomers: newCustomersAgg.data().count,
      salesSeries: Array.from(series.values()).map((entry) => ({
        label: entry.label,
        amount: fromMinorUnits(entry.paise),
        orders: entry.orders,
      })),
      shops: shopRows,
      topShopBySales: topSales
        ? { shopId: topSales.shopId, shopName: topSales.shopName, amount: topSales.totalSales }
        : null,
      topShopByCustomers: topCustomers
        ? { shopId: topCustomers.shopId, shopName: topCustomers.shopName, customers: topCustomers.customers }
        : null,
    };
    this.cache.set(cacheKey, response, CACHE_TTL_MS);
    return response;
  }

  async summary(): Promise<PlatformSummaryResponse> {
    const analytics = await this.platform(30);
    return {
      totalSales: analytics.totalSales,
      totalOrders: analytics.totalOrders,
      totalCustomers: analytics.totalCustomers,
      rangeDays: analytics.rangeDays,
      rangeSales: analytics.rangeSales,
      previousRangeSales: analytics.previousRangeSales,
      topShops: analytics.shops
        .filter((row) => row.totalSales > 0)
        .slice(0, 5)
        .map((row) => ({
          shopId: row.shopId,
          shopName: row.shopName,
          totalSales: row.totalSales,
          customers: row.customers,
        })),
    };
  }

  async customers(query: PlatformCustomersQuery): Promise<PaginatedResult<PlatformCustomerResponse>> {
    const limit = clampPageLimit(query.limit, DEFAULT_PAGE_LIMIT, MAX_PAGE_LIMIT);
    const search = query.search?.trim().toLowerCase() ?? '';
    const decoded = decodeCursor(query.cursor);
    const shopNames = new Map((await this.loadShops()).map((shop) => [shop.id, shop.shopName]));

    let ref: FirebaseFirestore.Query = this.db.collection(COLLECTIONS.CUSTOMERS);
    if (query.shopId) ref = ref.where('shopId', '==', query.shopId);
    if (query.isOnline === 'true' || query.isOnline === 'false') {
      ref = ref.where('isOnline', '==', query.isOnline === 'true');
    }
    ref = ref.orderBy('createdAt', 'desc').orderBy(FieldPath.documentId(), 'desc');
    if (decoded) ref = ref.startAfter(decoded.createdAt, decoded.id);

    const toRow = (doc: FirebaseFirestore.QueryDocumentSnapshot): PlatformCustomerResponse => {
      const data = doc.data() as Record<string, unknown>;
      const shopId = (data.shopId as string) ?? '';
      return {
        id: doc.id,
        shopId,
        shopName: shopNames.get(shopId) ?? 'Removed shop',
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
    };

    const snap = await ref.limit(search ? SEARCH_SCAN_LIMIT : limit + 1).get();
    const rows = snap.docs
      .map(toRow)
      .filter(
        (row) =>
          !search ||
          [row.name, row.username, row.phone, row.email, row.shopName].some((value) =>
            value.toLowerCase().includes(search),
          ),
      );
    const page = rows.slice(0, limit);
    const hasMore = rows.length > limit;
    const last = page[page.length - 1];
    return {
      items: page,
      hasMore,
      nextCursor: hasMore && last ? encodeCursor(last.createdAt, last.id) : null,
    };
  }
}
