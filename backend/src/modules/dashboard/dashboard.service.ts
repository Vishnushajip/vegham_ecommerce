import { Injectable } from '@nestjs/common';
import { FieldValue } from 'firebase-admin/firestore';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { TtlCacheService } from '../../infrastructure/cache/ttl-cache.service';
import {
  COLLECTIONS,
  DASHBOARD_SUMMARY_DOC,
  ShopApprovalStatus,
} from '../../common/constants/domain.constants';

export interface DashboardStats {
  totalShops: number;
  activeShops: number;
  pendingShops: number;
  rejectedShops: number;
  totalProducts: number;
  updatedAt: string;
}

const CACHE_KEY = 'dashboard:summary';
const CACHE_TTL_MS = 15 * 1000;

@Injectable()
export class DashboardService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly cache: TtlCacheService,
  ) {}

  private get summaryRef() {
    return this.firebase.firestore
      .collection(COLLECTIONS.DASHBOARD_STATS)
      .doc(DASHBOARD_SUMMARY_DOC);
  }

  async getStats(): Promise<DashboardStats> {
    const cached = this.cache.get<DashboardStats>(CACHE_KEY);
    if (cached) {
      return cached;
    }

    const doc = await this.summaryRef.get();
    if (doc.exists) {
      const data = doc.data() as Partial<DashboardStats>;
      const stats: DashboardStats = {
        totalShops: Math.max(0, Number(data.totalShops ?? 0)),
        activeShops: Math.max(0, Number(data.activeShops ?? 0)),
        pendingShops: Math.max(0, Number(data.pendingShops ?? 0)),
        rejectedShops: Math.max(0, Number(data.rejectedShops ?? 0)),
        totalProducts: Math.max(0, Number(data.totalProducts ?? 0)),
        updatedAt: data.updatedAt ?? new Date().toISOString(),
      };
      this.cache.set(CACHE_KEY, stats, CACHE_TTL_MS);
      return stats;
    }

    return this.recomputeStats();
  }

  async recomputeStats(): Promise<DashboardStats> {
    const db = this.firebase.firestore;
    const shopsCol = db.collection(COLLECTIONS.SHOPS);
    const productsCol = db.collection(COLLECTIONS.PRODUCTS);

    const [
      totalShopsSnap,
      activeShopsSnap,
      pendingShopsSnap,
      rejectedShopsSnap,
      totalProductsSnap,
    ] = await Promise.all([
      shopsCol.count().get(),
      shopsCol
        .where('approvalStatus', '==', ShopApprovalStatus.APPROVED)
        .where('isActive', '==', true)
        .count()
        .get(),
      shopsCol
        .where('approvalStatus', '==', ShopApprovalStatus.PENDING)
        .count()
        .get(),
      shopsCol
        .where('approvalStatus', '==', ShopApprovalStatus.REJECTED)
        .count()
        .get(),
      productsCol.where('isDeleted', '==', false).count().get(),
    ]);

    const stats: DashboardStats = {
      totalShops: totalShopsSnap.data().count,
      activeShops: activeShopsSnap.data().count,
      pendingShops: pendingShopsSnap.data().count,
      rejectedShops: rejectedShopsSnap.data().count,
      totalProducts: totalProductsSnap.data().count,
      updatedAt: new Date().toISOString(),
    };

    await this.summaryRef.set(stats);
    this.cache.set(CACHE_KEY, stats, CACHE_TTL_MS);
    return stats;
  }

  applyDeltaInTransaction(
    tx: FirebaseFirestore.Transaction,
    deltas: Partial<
      Pick<
        DashboardStats,
        | 'totalShops'
        | 'activeShops'
        | 'pendingShops'
        | 'rejectedShops'
        | 'totalProducts'
      >
    >,
  ): void {
    const payload: Record<string, unknown> = {
      updatedAt: new Date().toISOString(),
    };
    for (const [key, delta] of Object.entries(deltas)) {
      if (typeof delta === 'number' && delta !== 0) {
        payload[key] = FieldValue.increment(delta);
      }
    }
    tx.set(this.summaryRef, payload, { merge: true });
    this.invalidateCache();
  }

  invalidateCache(): void {
    this.cache.delete(CACHE_KEY);
  }
}
