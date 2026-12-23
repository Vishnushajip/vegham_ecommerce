process.env.ENFORCE_ENCRYPTION = 'false';
process.env.NODE_ENV = 'test';
process.env.RATE_LIMIT_MAX_GLOBAL = '100000';
process.env.RATE_LIMIT_MAX_AUTH = '100000';

import 'reflect-metadata';
import { createHash } from 'crypto';
import { Express } from 'express';
import request from 'supertest';
import { createConfiguredExpressApp } from '../src/bootstrap';
import {
  AccountStatus,
  COLLECTIONS,
  STAFF_LOGIN_DOMAIN,
  ShopApprovalStatus,
  UserRole,
} from '../src/common/constants/domain.constants';
import { FirebaseAdminService } from '../src/infrastructure/firebase/firebase-admin.service';
import { FakeAuth, FakeFirestore } from './support/fake-firebase';

const PASSWORD = 'Owner@12345';
const NEW_PASSWORD = 'Fresh#Pass2026';
const DAY_MS = 86_400_000;

describe('Platform administration end to end', () => {
  let app: Express;
  const db = new FakeFirestore();
  const auth = new FakeAuth();

  const login = (identifier: string, password = PASSWORD): string => {
    const email = identifier.includes('@') ? identifier : `${identifier}@${STAFF_LOGIN_DOMAIN}`;
    const token = auth.signIn(email, password);
    if (!token) throw new Error(`Cannot sign in as ${identifier}`);
    return token;
  };
  const get = (path: string, token: string, viewSession?: string) => {
    const req = request(app).get(`/api/v1${path}`).set('Authorization', `Bearer ${token}`);
    return viewSession ? req.set('X-View-Session', viewSession) : req;
  };
  const send = (
    method: 'post' | 'patch' | 'delete',
    path: string,
    token: string,
    body?: Record<string, unknown>,
    viewSession?: string,
  ) => {
    let req = request(app)[method](`/api/v1${path}`).set('Authorization', `Bearer ${token}`);
    if (viewSession) req = req.set('X-View-Session', viewSession);
    return body ? req.send(body) : req;
  };

  async function account(uid: string, email: string, role: UserRole, shopId: string | null) {
    await auth.createUser({ uid, email, password: PASSWORD });
    await db.collection(COLLECTIONS.USERS).doc(uid).set({
      id: uid,
      email,
      name: `${uid} name`,
      mobileNumber: '',
      role,
      shopId,
      accountStatus: AccountStatus.ACTIVE,
      createdAt: new Date().toISOString(),
    });
  }

  async function member(username: string, permissions: string[]): Promise<string> {
    const role = await send('post', '/iam/roles', admin(), {
      name: `Role ${username}`,
      permissions,
    });
    expect(role.status).toBe(201);
    const created = await send('post', '/iam/members', admin(), {
      name: `Member ${username}`,
      username,
      roleIds: [role.body.data.id],
    });
    expect(created.status).toBe(201);
    const first = login(username, created.body.data.credentials.temporaryPassword);
    expect(
      (await send('post', '/auth/change-password', first, { newPassword: NEW_PASSWORD })).status,
    ).toBe(201);
    return login(username, NEW_PASSWORD);
  }

  const admin = () => login('admin@vegham.demo');
  const ownerA = () => login('owner-a@example.com');

  const iso = (msAgo: number) => new Date(Date.now() - msAgo).toISOString();

  beforeAll(async () => {
    jest.spyOn(FirebaseAdminService.prototype, 'onModuleInit').mockImplementation(() => undefined);
    jest.spyOn(FirebaseAdminService.prototype, 'auth', 'get').mockReturnValue(auth as never);
    jest.spyOn(FirebaseAdminService.prototype, 'firestore', 'get').mockReturnValue(db as never);
    jest
      .spyOn(FirebaseAdminService.prototype, 'bucket', 'get')
      .mockReturnValue({ file: () => ({ delete: async () => undefined }) } as never);

    await account('admin-1', 'admin@vegham.demo', UserRole.ADMIN, null);
    await account('admin-2', 'second@vegham.demo', UserRole.ADMIN, null);
    const shops: Array<[string, string, string]> = [
      ['shop-a', 'owner-a', 'Alpha Mart'],
      ['shop-b', 'owner-b', 'Beta Fresh'],
      ['shop-c', 'owner-c', 'Gamma Grocers'],
    ];
    for (const [shopId, ownerId, shopName] of shops) {
      await account(ownerId, `${ownerId}@example.com`, UserRole.SHOP_OWNER, shopId);
      await db.collection(COLLECTIONS.SHOPS).doc(shopId).set({
        ownerId,
        ownerName: `${ownerId} name`,
        shopName,
        email: `${ownerId}@example.com`,
        mobileNumber: '',
        deliveryZone: 'Zone 1',
        photographPath: null,
        approvalStatus: ShopApprovalStatus.APPROVED,
        isActive: true,
        createdAt: iso(40 * DAY_MS),
      });
    }

    const orders: Array<[string, string, string, number, number]> = [
      ['o-1', 'shop-a', 'cust-a1', 50_000, 1],
      ['o-2', 'shop-a', 'cust-a1', 25_000, 3],
      ['o-3', 'shop-b', 'cust-b1', 120_000, 2],
      ['o-4', 'shop-b', 'cust-b2', 10_000, 45],
      ['o-5', 'shop-c', 'cust-c1', 5_000, 4],
    ];
    for (const [id, shopId, customerId, totalPaise, daysAgo] of orders) {
      await db.collection(COLLECTIONS.ORDERS).doc(id).set({
        shopId,
        customerId,
        customerName: customerId,
        totalPaise,
        paymentMethod: 'CASH',
        items: [],
        createdAt: iso(daysAgo * DAY_MS),
      });
    }
    const customers: Array<[string, string, string, number]> = [
      ['cust-a1', 'shop-a', 'Asha Kumar', 2],
      ['cust-a2', 'shop-a', 'Arun Das', 1],
      ['cust-a3', 'shop-a', 'Anil Paul', 5],
      ['cust-b1', 'shop-b', 'Bindu Raj', 1],
      ['cust-b2', 'shop-b', 'Biju Varghese', 60],
      ['cust-c1', 'shop-c', 'Chitra Nair', 3],
    ];
    for (const [id, shopId, name, daysAgo] of customers) {
      await db.collection(COLLECTIONS.CUSTOMERS).doc(id).set({
        shopId,
        name,
        username: name.toLowerCase().replace(/\s+/g, '.'),
        phone: '',
        email: '',
        isOnline: id.endsWith('1'),
        loyaltyPoints: 0,
        totalSpentPaise: 0,
        ordersCount: 0,
        createdAt: iso(daysAgo * DAY_MS),
      });
    }
    for (const [id, shopId] of [
      ['p-1', 'shop-a'],
      ['p-2', 'shop-c'],
      ['p-3', 'shop-c'],
    ]) {
      await db.collection(COLLECTIONS.PRODUCTS).doc(id).set({
        shopId,
        name: id,
        isDeleted: false,
        imagePath: null,
        createdAt: iso(DAY_MS),
      });
    }
    app = await createConfiguredExpressApp();
  });

  afterAll(() => jest.restoreAllMocks());

  describe('platform analytics', () => {
    it('totals sales and ranks every shop', async () => {
      const res = await get('/analytics/platform?days=30', admin());
      expect(res.status).toBe(200);
      const data = res.body.data;
      expect(data.rangeDays).toBe(30);
      expect(data.totalSales).toBe(2100);
      expect(data.totalOrders).toBe(5);
      expect(data.totalCustomers).toBe(6);
      expect(data.totalShops).toBe(3);
      expect(data.rangeSales).toBe(2000);
      expect(data.rangeOrders).toBe(4);
      expect(data.shops.map((s: { shopId: string }) => s.shopId)).toEqual([
        'shop-b',
        'shop-a',
        'shop-c',
      ]);
      expect(data.topShopBySales).toEqual({ shopId: 'shop-b', shopName: 'Beta Fresh', amount: 1300 });
      expect(data.topShopByCustomers).toEqual({
        shopId: 'shop-a',
        shopName: 'Alpha Mart',
        customers: 3,
      });
      const alpha = data.shops.find((s: { shopId: string }) => s.shopId === 'shop-a');
      expect(alpha).toMatchObject({ totalSales: 750, totalOrders: 2, customers: 3, rangeSales: 750 });
      expect(data.salesSeries).toHaveLength(30);
    });

    it('rejects unsupported ranges', async () => {
      expect((await get('/analytics/platform?days=15', admin())).status).toBe(400);
    });

    it('lists customers of every business with their shop', async () => {
      const all = await get('/analytics/platform/customers?limit=50', admin());
      expect(all.status).toBe(200);
      expect(all.body.data).toHaveLength(6);
      expect(all.body.data.find((c: { id: string }) => c.id === 'cust-b2').shopName).toBe('Beta Fresh');

      const byShop = await get('/analytics/platform/customers?shopId=shop-a', admin());
      expect(byShop.body.data.map((c: { id: string }) => c.id).sort()).toEqual([
        'cust-a1',
        'cust-a2',
        'cust-a3',
      ]);

      const search = await get('/analytics/platform/customers?search=gamma', admin());
      expect(search.body.data.map((c: { id: string }) => c.id)).toEqual(['cust-c1']);

      const paged = await get('/analytics/platform/customers?limit=4', admin());
      expect(paged.body.data).toHaveLength(4);
      expect(paged.body.pagination.hasMore).toBe(true);
      const next = await get(
        `/analytics/platform/customers?limit=4&cursor=${paged.body.pagination.nextCursor}`,
        admin(),
      );
      expect(next.body.data).toHaveLength(2);
      const ids = [...paged.body.data, ...next.body.data].map((c: { id: string }) => c.id);
      expect(new Set(ids).size).toBe(6);
    });

    it('follows role permissions', async () => {
      const dashboardOnly = await member('dash.only', ['dashboard.view']);
      expect((await get('/analytics/platform', dashboardOnly)).status).toBe(403);
      expect((await get('/analytics/platform/customers', dashboardOnly)).status).toBe(403);
      const summary = await get('/analytics/platform/summary', dashboardOnly);
      expect(summary.status).toBe(200);
      expect(summary.body.data.totalSales).toBe(2100);
      expect(summary.body.data.topShops[0].shopId).toBe('shop-b');

      const analyst = await member('analyst.ann', ['analytics.view']);
      expect((await get('/analytics/platform', analyst)).status).toBe(200);
      expect((await get('/shops', analyst)).status).toBe(403);

      expect((await get('/analytics/platform', ownerA())).status).toBe(403);
      expect((await get('/analytics/platform/summary', ownerA())).status).toBe(403);
    });
  });

  describe('shop view sessions', () => {
    let token = '';

    it('opens a read-only session bound to the admin', async () => {
      const res = await send('post', '/shops/shop-a/view-session', admin());
      expect(res.status).toBe(201);
      token = res.body.data.token;
      expect(token.length).toBeGreaterThanOrEqual(40);
      const minutes = (Date.parse(res.body.data.expiresAt) - Date.now()) / 60_000;
      expect(minutes).toBeGreaterThan(29);
      expect(minutes).toBeLessThanOrEqual(30);

      const stored = await db
        .collection(COLLECTIONS.SHOP_VIEW_SESSIONS)
        .doc(createHash('sha256').update(token).digest('hex'))
        .get();
      expect(stored.exists).toBe(true);
      expect(JSON.stringify(stored.data())).not.toContain(token);
    });

    it('shows the shop as its owner sees it', async () => {
      const me = await get('/auth/me', admin(), token);
      expect(me.status).toBe(200);
      const user = me.body.data.user;
      expect(user.role).toBe(UserRole.SHOP_OWNER);
      expect(user.uid).toBe('owner-a');
      expect(user.shopId).toBe('shop-a');
      expect(user.viewSession).toMatchObject({ shopId: 'shop-a', shopName: 'Alpha Mart', adminUid: 'admin-1' });
      expect(user.permissions.every((key: string) => key.endsWith('.view'))).toBe(true);
      expect(me.body.data.shop.id).toBe('shop-a');

      const orders = await get('/orders', admin(), token);
      expect(orders.status).toBe(200);
      expect(orders.body.data.every((o: { shopId: string }) => o.shopId === 'shop-a')).toBe(true);
      expect((await get('/customers', admin(), token)).status).toBe(200);
    });

    it('blocks every change while viewing', async () => {
      const res = await send('patch', '/shops/shop-a', admin(), { address: 'Changed street 1' }, token);
      expect(res.status).toBe(403);
      expect(res.body.errorCode).toBe('VIEW_ONLY_SESSION');
      const shop = await db.collection(COLLECTIONS.SHOPS).doc('shop-a').get();
      expect(shop.data()?.address).toBeUndefined();
    });

    it('rejects tokens of other admins, unknown tokens and unprivileged roles', async () => {
      const other = await get('/auth/me', login('second@vegham.demo'), token);
      expect(other.status).toBe(403);
      expect(other.body.errorCode).toBe('VIEW_SESSION_INVALID');

      const unknown = await get('/auth/me', admin(), 'not-a-real-session-token');
      expect(unknown.body.errorCode).toBe('VIEW_SESSION_INVALID');

      const viewer = await member('viewer.vik', ['shops.view']);
      expect((await send('post', '/shops/shop-a/view-session', viewer)).status).toBe(403);
      expect((await send('post', '/shops/shop-a/view-session', ownerA())).status).toBe(403);
    });

    it('expires after its time limit', async () => {
      const res = await send('post', '/shops/shop-b/view-session', admin());
      const expiring = res.body.data.token;
      expect((await get('/auth/me', admin(), token)).body.errorCode).toBe('VIEW_SESSION_EXPIRED');

      await db
        .collection(COLLECTIONS.SHOP_VIEW_SESSIONS)
        .doc(createHash('sha256').update(expiring).digest('hex'))
        .update({ expiresAt: iso(1000) });
      const expired = await get('/auth/me', admin(), expiring);
      expect(expired.status).toBe(403);
      expect(expired.body.errorCode).toBe('VIEW_SESSION_EXPIRED');
      expect((await get('/auth/me', admin())).body.data.user.role).toBe(UserRole.ADMIN);
    });

    it('ends on request and writes audit entries', async () => {
      const res = await send('post', '/shops/shop-a/view-session', admin());
      const active = res.body.data.token;
      expect((await get('/auth/me', admin(), active)).status).toBe(200);

      const ended = await send('post', '/shops/view-session/end', admin(), undefined, active);
      expect(ended.status).toBe(201);
      expect(ended.body.data.ended).toBe(true);
      expect((await get('/auth/me', admin(), active)).body.errorCode).toBe('VIEW_SESSION_EXPIRED');

      const logs = await db.collection(COLLECTIONS.AUDIT_LOGS).where('shopId', '==', 'shop-a').get();
      const actions = logs.docs.map((doc) => doc.data()?.action);
      expect(actions).toEqual(
        expect.arrayContaining(['SHOP_VIEW_SESSION_STARTED', 'SHOP_VIEW_SESSION_ENDED']),
      );
      expect(JSON.stringify(logs.docs.map((doc) => doc.data()))).not.toContain(active);
    });
  });

  describe('shop owner sign-in', () => {
    it('changes the owner name, email and password', async () => {
      const res = await send('patch', '/shops/shop-b/owner', admin(), {
        name: 'Vishnu',
        email: 'Vishnu.Owner@Example.com',
        password: '123456',
      });
      expect(res.status).toBe(200);
      expect(res.body.data.owner).toMatchObject({ name: 'Vishnu', email: 'vishnu.owner@example.com' });
      expect(res.body.data.passwordChanged).toBe(true);
      expect(res.body.data.shop.ownerName).toBe('Vishnu');
      expect(res.body.data.shop.email).toBe('vishnu.owner@example.com');

      expect(auth.signIn('owner-b@example.com', PASSWORD)).toBeNull();
      const fresh = login('vishnu.owner@example.com', '123456');
      const me = await get('/auth/me', fresh);
      expect(me.body.data.user.name).toBe('Vishnu');

      const owner = await get('/shops/shop-b/owner', admin());
      expect(owner.body.data).toMatchObject({ uid: 'owner-b', name: 'Vishnu' });

      const logs = await db.collection(COLLECTIONS.AUDIT_LOGS).where('shopId', '==', 'shop-b').get();
      const entry = logs.docs.map((doc) => doc.data()).find((d) => d?.action === 'SHOP_OWNER_UPDATED');
      expect(entry?.metadata).toEqual({ fields: ['name', 'email'], passwordChanged: true });
      expect(JSON.stringify(entry)).not.toContain('123456');
    });

    it('validates input and permissions', async () => {
      const taken = await send('patch', '/shops/shop-b/owner', admin(), {
        email: 'owner-a@example.com',
      });
      expect(taken.status).toBe(409);
      expect(taken.body.errorCode).toBe('EMAIL_IN_USE');

      expect(
        (await send('patch', '/shops/shop-b/owner', admin(), { password: '12345' })).status,
      ).toBe(400);
      expect((await send('patch', '/shops/missing/owner', admin(), { name: 'X Y' })).status).toBe(404);

      const editor = await member('editor.eva', ['shops.view', 'shops.edit']);
      expect((await send('patch', '/shops/shop-b/owner', editor, { name: 'Nope' })).status).toBe(403);
      expect((await send('patch', '/shops/shop-b/owner', ownerA(), { name: 'Nope' })).status).toBe(403);
    });
  });

  describe('shop deletion', () => {
    it('requires the delete permission and the exact shop name', async () => {
      const manager = await member('manager.mo', ['shops.view', 'shops.edit', 'shops.manage']);
      expect(
        (await send('post', '/shops/shop-c/delete', manager, { confirmName: 'Gamma Grocers' })).status,
      ).toBe(403);

      const wrong = await send('post', '/shops/shop-c/delete', admin(), { confirmName: 'Gamma' });
      expect(wrong.status).toBe(400);
      expect(wrong.body.errorCode).toBe('CONFIRMATION_MISMATCH');
      expect((await db.collection(COLLECTIONS.SHOPS).doc('shop-c').get()).exists).toBe(true);
    });

    it('removes the shop with its records and owner account', async () => {
      const before = await get('/dashboard', admin());
      const res = await send('post', '/shops/shop-c/delete', admin(), {
        confirmName: 'gamma grocers',
      });
      expect(res.status).toBe(201);
      expect(res.body.data.removed).toMatchObject({
        products: 2,
        orders: 1,
        customers: 1,
        ownerAccount: true,
      });

      expect((await db.collection(COLLECTIONS.SHOPS).doc('shop-c').get()).exists).toBe(false);
      expect((await db.collection(COLLECTIONS.ORDERS).where('shopId', '==', 'shop-c').get()).size).toBe(0);
      expect((await db.collection(COLLECTIONS.PRODUCTS).where('shopId', '==', 'shop-c').get()).size).toBe(0);
      expect((await db.collection(COLLECTIONS.USERS).doc('owner-c').get()).exists).toBe(false);
      expect(auth.signIn('owner-c@example.com', PASSWORD)).toBeNull();
      expect((await db.collection(COLLECTIONS.SHOPS).doc('shop-a').get()).exists).toBe(true);

      const after = await get('/dashboard', admin());
      expect(after.body.data.totalShops).toBe(before.body.data.totalShops - 1);
      expect(after.body.data.totalProducts).toBe(1);

      const analytics = await get('/analytics/platform?days=30', admin());
      expect(analytics.body.data.totalShops).toBe(2);
      expect(analytics.body.data.shops.map((s: { shopId: string }) => s.shopId)).not.toContain('shop-c');
    });
  });
});
