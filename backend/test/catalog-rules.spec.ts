import { HttpStatus } from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import { validate } from 'class-validator';
import {
  AccountStatus,
  COLLECTIONS,
  DeliveryZone,
  ProductUnit,
  ShopApprovalStatus,
  UserRole,
} from '../src/common/constants/domain.constants';
import { AuthUser } from '../src/common/types/api.types';
import { AppException } from '../src/common/utils/helpers';
import { mobileNumberVariants } from '../src/common/utils/business-rules';
import { TtlCacheService } from '../src/infrastructure/cache/ttl-cache.service';
import { CategoriesService } from '../src/modules/categories/categories.service';
import { CreateProductDto } from '../src/modules/products/dto/product.dto';
import { ProductsService } from '../src/modules/products/products.service';
import { CreateShopDto } from '../src/modules/shops/dto/shop.dto';
import { ShopsService } from '../src/modules/shops/shops.service';

type Data = Record<string, unknown>;
type Filter = { field: string; op: string; value: unknown };
type Order = { field: unknown; dir: 'asc' | 'desc' };

class MemorySnapshot {
  constructor(
    readonly id: string,
    private readonly value: Data | undefined,
  ) {}
  get exists(): boolean {
    return this.value !== undefined;
  }
  data(): Data | undefined {
    return this.value ? { ...this.value } : undefined;
  }
  get(field: string): unknown {
    return this.value?.[field];
  }
}

class MemoryDb {
  private readonly store = new Map<string, Map<string, Data>>();
  private sequence = 0;

  table(name: string): Map<string, Data> {
    let table = this.store.get(name);
    if (!table) {
      table = new Map();
      this.store.set(name, table);
    }
    return table;
  }

  nextId(): string {
    this.sequence += 1;
    return `auto-${String(this.sequence).padStart(6, '0')}`;
  }

  collection(name: string): MemoryQuery {
    return new MemoryQuery(this, name);
  }

  async runTransaction<T>(work: (tx: MemoryTransaction) => Promise<T>): Promise<T> {
    const tx = new MemoryTransaction();
    const result = await work(tx);
    tx.commit();
    return result;
  }
}

class MemoryDocRef {
  constructor(
    private readonly db: MemoryDb,
    private readonly collectionName: string,
    readonly id: string,
  ) {}
  async get(): Promise<MemorySnapshot> {
    return new MemorySnapshot(this.id, this.db.table(this.collectionName).get(this.id));
  }
  async set(data: Data): Promise<void> {
    this.db.table(this.collectionName).set(this.id, { ...data });
  }
  async update(data: Data): Promise<void> {
    const table = this.db.table(this.collectionName);
    const current = table.get(this.id);
    if (!current) {
      throw new Error(`NOT_FOUND: ${this.collectionName}/${this.id}`);
    }
    table.set(this.id, { ...current, ...data });
  }
}

class MemoryQuery {
  constructor(
    private readonly db: MemoryDb,
    private readonly collectionName: string,
    private readonly filters: Filter[] = [],
    private readonly orders: Order[] = [],
    private readonly after: unknown[] | null = null,
    private readonly max: number | null = null,
  ) {}

  private with(changes: {
    filters?: Filter[];
    orders?: Order[];
    after?: unknown[] | null;
    max?: number | null;
  }): MemoryQuery {
    return new MemoryQuery(
      this.db,
      this.collectionName,
      changes.filters ?? this.filters,
      changes.orders ?? this.orders,
      changes.after !== undefined ? changes.after : this.after,
      changes.max !== undefined ? changes.max : this.max,
    );
  }

  doc(id?: string): MemoryDocRef {
    return new MemoryDocRef(this.db, this.collectionName, id ?? this.db.nextId());
  }
  where(field: string, op: string, value: unknown): MemoryQuery {
    return this.with({ filters: [...this.filters, { field, op, value }] });
  }
  orderBy(field: unknown, dir: 'asc' | 'desc' = 'asc'): MemoryQuery {
    return this.with({ orders: [...this.orders, { field, dir }] });
  }
  startAfter(...values: unknown[]): MemoryQuery {
    return this.with({ after: values });
  }
  limit(count: number): MemoryQuery {
    return this.with({ max: count });
  }

  private sortValue(id: string, data: Data, field: unknown): unknown {
    return typeof field === 'string' ? data[field] : id;
  }

  private compare(a: unknown[], b: unknown[]): number {
    for (let i = 0; i < this.orders.length; i++) {
      const left = String(a[i]);
      const right = String(b[i]);
      if (left !== right) {
        const ascending = left < right ? -1 : 1;
        return this.orders[i].dir === 'desc' ? -ascending : ascending;
      }
    }
    return 0;
  }

  async get(): Promise<{ docs: MemorySnapshot[]; empty: boolean; size: number }> {
    let rows = [...this.db.table(this.collectionName).entries()].filter(
      ([, data]) =>
        this.filters.every((filter) =>
          filter.op === 'in'
            ? (filter.value as unknown[]).includes(data[filter.field])
            : data[filter.field] === filter.value,
        ),
    );
    const keyOf = (id: string, data: Data) =>
      this.orders.map((order) => this.sortValue(id, data, order.field));
    rows.sort(([idA, a], [idB, b]) => this.compare(keyOf(idA, a), keyOf(idB, b)));
    if (this.after) {
      const after = this.after;
      rows = rows.filter(([id, data]) => this.compare(keyOf(id, data), after) > 0);
    }
    if (this.max !== null) {
      rows = rows.slice(0, this.max);
    }
    const docs = rows.map(([id, data]) => new MemorySnapshot(id, { ...data }));
    return { docs, empty: docs.length === 0, size: docs.length };
  }
}

class MemoryTransaction {
  private readonly writes: Array<() => Promise<void>> = [];
  async get(target: MemoryDocRef | MemoryQuery) {
    return target.get();
  }
  set(ref: MemoryDocRef, data: Data): void {
    this.writes.push(() => ref.set(data));
  }
  update(ref: MemoryDocRef, data: Data): void {
    this.writes.push(() => ref.update(data));
  }
  commit(): void {
    for (const write of this.writes) {
      void write();
    }
  }
}

const CATEGORIES = [
  { id: 'groceries', name: 'Groceries', type: 'BOTH', sortOrder: 1, isActive: true },
  { id: 'beverages', name: 'Beverages', type: 'PRODUCT', sortOrder: 2, isActive: true },
];

function makeUser(overrides: Partial<AuthUser> & Pick<AuthUser, 'uid' | 'role'>): AuthUser {
  return {
    email: `${overrides.uid}@example.test`,
    name: 'Test User',
    mobileNumber: '',
    shopId: null,
    accountStatus: AccountStatus.ACTIVE,
    ...overrides,
  } as AuthUser;
}

function shopDto(overrides: Partial<CreateShopDto> = {}): CreateShopDto {
  return {
    ownerName: 'Asha Nair',
    shopName: 'Asha Fresh',
    mobileNumber: '+919800000001',
    email: 'asha@example.test',
    categoryId: 'groceries',
    address: 'MG Road, Kochi, Kerala',
    deliveryZone: DeliveryZone.ZONE_2,
    latitude: 9.97,
    longitude: 76.28,
    ...overrides,
  } as CreateShopDto;
}

function productDto(overrides: Partial<CreateProductDto> = {}): CreateProductDto {
  return {
    name: 'Matta Rice',
    categoryId: 'groceries',
    sellingPrice: 80,
    offerPrice: 72,
    unit: ProductUnit.KILOGRAM,
    availableQuantity: 10,
    description: 'Kerala red parboiled rice.',
    ...overrides,
  } as CreateProductDto;
}

async function expectAppError(promise: Promise<unknown>, code: string, status: HttpStatus) {
  const error = await promise.then(
    () => null,
    (caught: unknown) => caught,
  );
  expect(error).toBeInstanceOf(AppException);
  expect((error as AppException).errorCode).toBe(code);
  expect((error as AppException).getStatus()).toBe(status);
}

function setup() {
  const db = new MemoryDb();
  for (const category of CATEGORIES) {
    db.table(COLLECTIONS.CATEGORIES).set(category.id, { ...category });
  }
  const firebase = { firestore: db };
  const deltas: Array<Record<string, number>> = [];
  const dashboard = {
    applyDeltaInTransaction: jest.fn((_tx: unknown, change: Record<string, number>) => {
      deltas.push(change);
    }),
    invalidateCache: jest.fn(),
  };
  const audit = { record: jest.fn().mockResolvedValue(undefined) };
  const storage = { deleteFile: jest.fn().mockResolvedValue(undefined) };
  const categories = new CategoriesService(firebase as never, new TtlCacheService());
  const shops = new ShopsService(
    firebase as never,
    dashboard as never,
    categories,
    audit as never,
  );
  const products = new ProductsService(
    firebase as never,
    storage as never,
    dashboard as never,
    categories,
    audit as never,
  );
  return { db, shops, products, deltas, storage, audit };
}

function auditEntries(audit: { record: jest.Mock }): Array<Record<string, unknown>> {
  return audit.record.mock.calls.map(([entry]) => entry as Record<string, unknown>);
}

function seedApprovedShop(db: MemoryDb, shopId: string, ownerId: string) {
  db.table(COLLECTIONS.SHOPS).set(shopId, {
    ownerId,
    ownerName: 'Owner',
    shopName: shopId,
    shopNameNormalized: shopId,
    mobileNumber: `+91${shopId.length}000000000`.slice(0, 13),
    email: `${ownerId}@example.test`,
    categoryId: 'groceries',
    address: 'Somewhere, Kerala',
    deliveryZone: DeliveryZone.ZONE_1,
    photographPath: null,
    latitude: 10,
    longitude: 76,
    approvalStatus: ShopApprovalStatus.APPROVED,
    isActive: true,
    createdAt: '2026-12-01T00:00:00.000Z',
    updatedAt: '2026-12-01T00:00:00.000Z',
  });
}

async function collectAllPages<T extends { id: string }>(
  fetchPage: (cursor?: string) => Promise<{ items: T[]; nextCursor: string | null; hasMore: boolean }>,
): Promise<T[]> {
  const seen: T[] = [];
  let cursor: string | undefined;
  for (let page = 0; page < 50; page++) {
    const result = await fetchPage(cursor);
    seen.push(...result.items);
    if (!result.hasMore) {
      return seen;
    }
    expect(result.nextCursor).toBeTruthy();
    cursor = result.nextCursor ?? undefined;
  }
  throw new Error('Pagination did not terminate.');
}

describe('mobileNumberVariants', () => {
  it('treats +91, 91 and bare ten-digit forms as the same number', () => {
    const variants = mobileNumberVariants('9847123456');
    expect(variants).toEqual(
      expect.arrayContaining(['9847123456', '919847123456', '+919847123456']),
    );
    expect(mobileNumberVariants('+919847123456')).toEqual(
      expect.arrayContaining(['9847123456']),
    );
  });
});

describe('Shop registration rules', () => {
  it('registers a new shop as pending and counts it on the dashboard', async () => {
    const { db, shops, deltas } = setup();
    db.table(COLLECTIONS.USERS).set('owner-1', { role: UserRole.SHOP_OWNER, shopId: null });

    const shop = await shops.registerByOwner(
      makeUser({ uid: 'owner-1', role: UserRole.SHOP_OWNER }),
      shopDto({ photographPath: 'shops/owner-1/0b1f6a2e-4c1d-4f7e-9a51-3c2d1e0f9a8b.jpg' }),
    );

    expect(shop.approvalStatus).toBe(ShopApprovalStatus.PENDING);
    expect(shop.isActive).toBe(false);
    expect(db.table(COLLECTIONS.USERS).get('owner-1')?.shopId).toBe(shop.id);
    expect(deltas).toEqual([{ totalShops: 1, pendingShops: 1 }]);
  });

  it('rejects a second submission even when the caller token predates the first one', async () => {
    const { db, shops } = setup();
    db.table(COLLECTIONS.USERS).set('owner-1', { role: UserRole.SHOP_OWNER, shopId: null });
    const staleUser = makeUser({ uid: 'owner-1', role: UserRole.SHOP_OWNER });

    await shops.registerByOwner(staleUser, shopDto());
    await expectAppError(
      shops.registerByOwner(staleUser, shopDto({ mobileNumber: '+919800000002' })),
      'SHOP_ALREADY_EXISTS',
      HttpStatus.CONFLICT,
    );
    expect(db.table(COLLECTIONS.SHOPS).size).toBe(1);
  });

  it('rejects a shop whose mobile number is already registered in another format', async () => {
    const { db, shops } = setup();
    seedApprovedShop(db, 'shop-existing', 'owner-x');
    db.table(COLLECTIONS.SHOPS).get('shop-existing')!.mobileNumber = '+919847123456';
    db.table(COLLECTIONS.USERS).set('owner-2', { role: UserRole.SHOP_OWNER, shopId: null });

    await expectAppError(
      shops.registerByOwner(
        makeUser({ uid: 'owner-2', role: UserRole.SHOP_OWNER }),
        shopDto({ mobileNumber: '9847123456' }),
      ),
      'DUPLICATE_MOBILE_NUMBER',
      HttpStatus.CONFLICT,
    );
  });

  it('rejects a photograph uploaded by a different account', async () => {
    const { db, shops } = setup();
    db.table(COLLECTIONS.USERS).set('owner-3', { role: UserRole.SHOP_OWNER, shopId: null });

    await expectAppError(
      shops.registerByOwner(
        makeUser({ uid: 'owner-3', role: UserRole.SHOP_OWNER }),
        shopDto({ photographPath: 'shops/someone-else/0b1f6a2e-4c1d-4f7e-9a51-3c2d1e0f9a8b.jpg' }),
      ),
      'INVALID_IMAGE_PATH',
      HttpStatus.BAD_REQUEST,
    );
  });

  it('rejects a product-only category for a shop', async () => {
    const { db, shops } = setup();
    db.table(COLLECTIONS.USERS).set('owner-4', { role: UserRole.SHOP_OWNER, shopId: null });

    await expectAppError(
      shops.registerByOwner(
        makeUser({ uid: 'owner-4', role: UserRole.SHOP_OWNER }),
        shopDto({ categoryId: 'beverages' }),
      ),
      'INVALID_CATEGORY',
      HttpStatus.BAD_REQUEST,
    );
  });

  it('lets an owner save shop details without re-uploading a photo chosen by an admin', async () => {
    const { db, shops } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    db.table(COLLECTIONS.SHOPS).get('shop-a')!.photographPath =
      'shops/admin-1/0b1f6a2e-4c1d-4f7e-9a51-3c2d1e0f9a8b.jpg';

    const updated = await shops.update(
      'shop-a',
      {
        address: 'New Market Road, Kochi',
        photographPath: 'shops/admin-1/0b1f6a2e-4c1d-4f7e-9a51-3c2d1e0f9a8b.jpg',
      },
      makeUser({ uid: 'owner-a', role: UserRole.SHOP_OWNER, shopId: 'shop-a' }),
    );
    expect(updated.address).toBe('New Market Road, Kochi');
  });
});

describe('Shop team access and activity log', () => {
  const staffOf = (shopId: string, allowedPages: string[] = []) =>
    makeUser({
      uid: `staff-${shopId}`,
      role: UserRole.SHOP_STAFF,
      shopId,
      allowedPages: allowedPages as AuthUser['allowedPages'],
    });

  it('lets employees open and edit their own shop and refuses everyone from other shops', async () => {
    const { db, shops } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    seedApprovedShop(db, 'shop-b', 'owner-b');

    expect((await shops.getById('shop-a', staffOf('shop-a'))).id).toBe('shop-a');
    const updated = await shops.update(
      'shop-a',
      { address: 'Broadway, Kochi' },
      staffOf('shop-a'),
    );
    expect(updated.address).toBe('Broadway, Kochi');

    const outsiders = [
      staffOf('shop-b'),
      makeUser({ uid: 'owner-b', role: UserRole.SHOP_OWNER, shopId: 'shop-b' }),
    ];
    for (const outsider of outsiders) {
      await expectAppError(shops.getById('shop-a', outsider), 'FORBIDDEN', HttpStatus.FORBIDDEN);
      await expectAppError(
        shops.update('shop-a', { address: 'Elsewhere' }, outsider),
        'FORBIDDEN',
        HttpStatus.FORBIDDEN,
      );
    }
    expect(db.table(COLLECTIONS.SHOPS).get('shop-a')!.address).toBe('Broadway, Kochi');
  });

  it('logs shop edits against the shop with only the fields that changed', async () => {
    const { db, shops, audit } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');

    await shops.update(
      'shop-a',
      { shopName: 'shop-a', address: 'Broadway, Kochi' },
      staffOf('shop-a'),
    );
    await shops.update('shop-a', { address: 'Broadway, Kochi' }, staffOf('shop-a'));

    expect(auditEntries(audit)).toEqual([
      expect.objectContaining({
        action: 'SHOP_UPDATED',
        actorId: 'staff-shop-a',
        actorName: 'Test User',
        targetId: 'shop-a',
        targetName: 'shop-a',
        shopId: 'shop-a',
        metadata: { fields: ['address'] },
      }),
    ]);
  });

  it('only logs a status change when the shop status actually changes', async () => {
    const { db, shops, audit, deltas } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    const admin = makeUser({ uid: 'admin-1', role: UserRole.ADMIN });

    await shops.setActive('shop-a', admin, true);
    expect(audit.record).not.toHaveBeenCalled();
    expect(deltas).toHaveLength(0);

    await shops.setActive('shop-a', admin, false);
    expect(auditEntries(audit)).toEqual([
      expect.objectContaining({ action: 'SHOP_DEACTIVATED', shopId: 'shop-a' }),
    ]);
    expect(deltas).toEqual([{ activeShops: -1 }]);
  });

  it('logs every product change against the shop that owns the product', async () => {
    const { db, products, audit } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    const employee = staffOf('shop-a');

    const created = await products.create(productDto(), employee);
    await products.update(created.id, { sellingPrice: 90, offerPrice: 72 }, employee);
    await products.update(created.id, { description: 'Kerala red parboiled rice.' }, employee);
    await products.setAvailability(created.id, false, employee);
    await products.setAvailability(created.id, false, employee);
    await products.remove(created.id, employee);

    const entries = auditEntries(audit);
    expect(entries.map((entry) => entry.action)).toEqual([
      'PRODUCT_CREATED',
      'PRODUCT_UPDATED',
      'PRODUCT_MARKED_UNAVAILABLE',
      'PRODUCT_DELETED',
    ]);
    for (const entry of entries) {
      expect(entry).toEqual(
        expect.objectContaining({
          shopId: 'shop-a',
          targetId: created.id,
          targetName: 'Matta Rice',
          actorId: 'staff-shop-a',
        }),
      );
    }
    expect(entries[1].metadata).toEqual({ fields: ['sellingPricePaise'] });
  });
});

describe('Shop search pagination', () => {
  it('finds every match even when matches are spread beyond the first scanned batch', async () => {
    const { db, shops } = setup();
    const matchIndexes = new Set([5, 120, 140]);
    for (let i = 0; i < 150; i++) {
      const name = matchIndexes.has(i) ? `Spice Garden ${i}` : `Fresh Mart ${i}`;
      const createdAt = new Date(Date.UTC(2026, 11, 1) - i * 60000).toISOString();
      db.table(COLLECTIONS.SHOPS).set(`shop-${String(i).padStart(3, '0')}`, {
        ownerId: `owner-${i}`,
        ownerName: 'Owner',
        shopName: name,
        shopNameNormalized: name.toLowerCase(),
        mobileNumber: `+9198${String(i).padStart(8, '0')}`,
        email: `owner${i}@example.test`,
        address: 'Kerala',
        approvalStatus: ShopApprovalStatus.APPROVED,
        isActive: true,
        createdAt,
      });
    }

    const results = await collectAllPages((cursor) =>
      shops.list({ search: 'spice', limit: 2, cursor }),
    );
    expect(results.map((shop) => shop.shopName)).toEqual([
      'Spice Garden 5',
      'Spice Garden 120',
      'Spice Garden 140',
    ]);
  });

  it('pages through plain listings without duplicates or gaps', async () => {
    const { db, shops } = setup();
    for (let i = 0; i < 23; i++) {
      db.table(COLLECTIONS.SHOPS).set(`shop-${String(i).padStart(2, '0')}`, {
        shopName: `Shop ${i}`,
        shopNameNormalized: `shop ${i}`,
        ownerName: 'Owner',
        mobileNumber: '',
        email: '',
        createdAt: '2026-12-01T00:00:00.000Z',
      });
    }
    const results = await collectAllPages((cursor) => shops.list({ limit: 10, cursor }));
    expect(new Set(results.map((shop) => shop.id)).size).toBe(23);
  });
});

describe('Product rules', () => {
  const ownerA = () =>
    makeUser({ uid: 'owner-a', role: UserRole.SHOP_OWNER, shopId: 'shop-a' });

  it('rejects an offer price of zero in the request DTO', async () => {
    const dto = plainToInstance(CreateProductDto, { ...productDto(), offerPrice: 0 });
    const errors = await validate(dto);
    expect(errors.map((error) => error.property)).toContain('offerPrice');
  });

  it('rejects offer prices that are zero or above the selling price', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');

    await expectAppError(
      products.create(productDto({ offerPrice: 0 }), ownerA()),
      'INVALID_OFFER_PRICE',
      HttpStatus.BAD_REQUEST,
    );
    await expectAppError(
      products.create(productDto({ offerPrice: 81 }), ownerA()),
      'INVALID_OFFER_PRICE',
      HttpStatus.BAD_REQUEST,
    );
  });

  it('blocks a duplicate product name and unit within one shop only', async () => {
    const { db, products, deltas } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    seedApprovedShop(db, 'shop-b', 'owner-b');

    await products.create(productDto(), ownerA());
    await expectAppError(
      products.create(productDto({ name: '  matta   RICE ' }), ownerA()),
      'DUPLICATE_PRODUCT',
      HttpStatus.CONFLICT,
    );
    await products.create(productDto({ unit: ProductUnit.PACK }), ownerA());
    await products.create(
      productDto(),
      makeUser({ uid: 'owner-b', role: UserRole.SHOP_OWNER, shopId: 'shop-b' }),
    );
    expect(deltas).toHaveLength(3);
  });

  it('rejects renaming a product onto another product of the same shop', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    await products.create(productDto({ name: 'Coconut Oil', unit: ProductUnit.LITRE }), ownerA());
    const rice = await products.create(productDto(), ownerA());

    await expectAppError(
      products.update(rice.id, { name: 'Coconut Oil', unit: ProductUnit.LITRE }, ownerA()),
      'DUPLICATE_PRODUCT',
      HttpStatus.CONFLICT,
    );
    const renamed = await products.update(rice.id, { name: 'Matta Rice Premium' }, ownerA());
    expect(renamed.name).toBe('Matta Rice Premium');
  });

  it('only accepts product images uploaded for the same shop', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');

    await expectAppError(
      products.create(
        productDto({ imagePath: 'products/shop-b/0b1f6a2e-4c1d-4f7e-9a51-3c2d1e0f9a8b.png' }),
        ownerA(),
      ),
      'INVALID_IMAGE_PATH',
      HttpStatus.BAD_REQUEST,
    );
    const created = await products.create(
      productDto({ imagePath: 'products/shop-a/0b1f6a2e-4c1d-4f7e-9a51-3c2d1e0f9a8b.png' }),
      ownerA(),
    );
    expect(created.imagePath).toContain('products/shop-a/');
  });

  it('keeps zero-quantity products out of stock and refuses to mark them available', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    const created = await products.create(
      productDto({ availableQuantity: 0, isAvailable: true }),
      ownerA(),
    );
    expect(created.isAvailable).toBe(false);
    await expectAppError(
      products.setAvailability(created.id, true, ownerA()),
      'OUT_OF_STOCK',
      HttpStatus.CONFLICT,
    );
  });

  it('blocks product changes while the shop is pending approval', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-p', 'owner-p');
    db.table(COLLECTIONS.SHOPS).get('shop-p')!.approvalStatus = ShopApprovalStatus.PENDING;

    await expectAppError(
      products.create(
        productDto(),
        makeUser({ uid: 'owner-p', role: UserRole.SHOP_OWNER, shopId: 'shop-p' }),
      ),
      'SHOP_PENDING_APPROVAL',
      HttpStatus.FORBIDDEN,
    );
  });

  it('rejects a shop-only category for a product', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    db.table(COLLECTIONS.CATEGORIES).set('stores', {
      name: 'Stores',
      type: 'SHOP',
      sortOrder: 3,
      isActive: true,
    });

    await expectAppError(
      products.create(productDto({ categoryId: 'stores' }), ownerA()),
      'INVALID_CATEGORY',
      HttpStatus.BAD_REQUEST,
    );
  });

  it('searches products beyond the first batch for a shop', async () => {
    const { db, products } = setup();
    seedApprovedShop(db, 'shop-a', 'owner-a');
    for (let i = 0; i < 130; i++) {
      const name = i === 125 ? 'Cardamom Pods' : `Item ${i}`;
      db.table(COLLECTIONS.PRODUCTS).set(`prod-${String(i).padStart(3, '0')}`, {
        shopId: 'shop-a',
        name,
        nameNormalized: name.toLowerCase(),
        categoryId: 'groceries',
        imagePath: null,
        sellingPricePaise: 1000,
        offerPricePaise: null,
        unit: ProductUnit.PACK,
        availableQuantity: 5,
        description: 'Packed goods.',
        isAvailable: true,
        isDeleted: false,
        createdAt: new Date(Date.UTC(2026, 11, 1) - i * 60000).toISOString(),
        updatedAt: '2026-12-01T00:00:00.000Z',
      });
    }

    const results = await collectAllPages((cursor) =>
      products.list({ search: 'cardamom', limit: 5, cursor }, ownerA()),
    );
    expect(results.map((product) => product.name)).toEqual(['Cardamom Pods']);
  });
});
