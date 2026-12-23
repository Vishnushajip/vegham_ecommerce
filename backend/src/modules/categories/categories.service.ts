import { Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { TtlCacheService } from '../../infrastructure/cache/ttl-cache.service';
import { COLLECTIONS } from '../../common/constants/domain.constants';

export interface CategoryRecord {
  id: string;
  name: string;
  type: 'SHOP' | 'PRODUCT' | 'BOTH';
  sortOrder: number;
  isActive: boolean;
}

const CACHE_KEY = 'categories:all';
const CACHE_TTL_MS = 5 * 60 * 1000;

@Injectable()
export class CategoriesService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly cache: TtlCacheService,
  ) {}

  async list(type?: 'SHOP' | 'PRODUCT'): Promise<CategoryRecord[]> {
    let all = this.cache.get<CategoryRecord[]>(CACHE_KEY);
    if (!all) {
      const snapshot = await this.firebase.firestore
        .collection(COLLECTIONS.CATEGORIES)
        .orderBy('sortOrder', 'asc')
        .get();
      all = snapshot.docs
        .map((doc) => ({ id: doc.id, ...(doc.data() as Omit<CategoryRecord, 'id'>) }))
        .filter((item) => item.isActive !== false);
      this.cache.set(CACHE_KEY, all, CACHE_TTL_MS);
    }
    if (!type) {
      return all;
    }
    return all.filter((item) => item.type === type || item.type === 'BOTH');
  }

  async exists(
    categoryId: string,
    scope?: 'SHOP' | 'PRODUCT',
  ): Promise<boolean> {
    const categories = await this.list(scope);
    return categories.some((item) => item.id === categoryId);
  }

  invalidateCache(): void {
    this.cache.delete(CACHE_KEY);
  }
}
