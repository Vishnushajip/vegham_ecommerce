process.env.ENFORCE_ENCRYPTION = 'false';
process.env.NODE_ENV = 'test';
process.env.RATE_LIMIT_MAX_GLOBAL = '100000';
process.env.RATE_LIMIT_MAX_AUTH = '100000';

import 'reflect-metadata';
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
import { buildDemoData, DemoData, DemoProduct } from '../src/scripts/demo-data';
import { FakeAuth, FakeFirestore } from './support/fake-firebase';

const NOW = Date.now();
const PASSWORD = 'Owner@12345';

const products: DemoProduct[] = [
  { id: 'p1', name: 'Matta Rice', unit: 'kg', unitPricePaise: 7600 },
  { id: 'p2', name: 'Toned Milk', unit: 'litre', unitPricePaise: 5600 },
  { id: 'p3', name: 'Filter Coffee', unit: 'pack', unitPricePaise: 29500 },
  { id: 'p4', name: 'Tomatoes', unit: 'kg', unitPricePaise: 3600 },
];

describe('Shop IAM end to end', () => {
  let app: Express;
  const db = new FakeFirestore();
  const auth = new FakeAuth();
  const demo: Record<string, DemoData> = {};

  const tokenFor = (identifier: string, password = PASSWORD): string => {
    const email = identifier.includes('@')
      ? identifier
      : `${identifier}@${STAFF_LOGIN_DOMAIN}`;
    const token = auth.signIn(email, password);
    if (!token) throw new Error(`Cannot sign in as ${identifier}`);
    return token;
  };

  const get = (path: string, token: string) =>
    request(app).get(`/api/v1${path}`).set('Authorization', `Bearer ${token}`);
  const send = (
    method: 'post' | 'patch' | 'delete',
    path: string,
    token: string,
    body?: Record<string, unknown>,
  ) => {
    const req = request(app)[method](`/api/v1${path}`).set(
      'Authorization',
      `Bearer ${token}`,
    );
    return body ? req.send(body) : req;
  };

  async function registerAccount(
    uid: string,
    email: string,
    role: UserRole,
    shopId: string | null,
  ) {
    await auth.createUser({ uid, email, password: PASSWORD });
    await db.collection(COLLECTIONS.USERS).doc(uid).set({
      id: uid,
      email,
      name: uid,
      mobileNumber: '',
      role,
      shopId,
      accountStatus: AccountStatus.ACTIVE,
      createdAt: new Date().toISOString(),
    });
  }

  beforeAll(async () => {
    jest
      .spyOn(FirebaseAdminService.prototype, 'onModuleInit')
      .mockImplementation(() => undefined);
    jest
      .spyOn(FirebaseAdminService.prototype, 'auth', 'get')
      .mockReturnValue(auth as never);
    jest
      .spyOn(FirebaseAdminService.prototype, 'firestore', 'get')
      .mockReturnValue(db as never);

    await registerAccount('admin-1', 'admin@vegham.demo', UserRole.ADMIN, null);
    for (const [shopId, ownerId] of [
      ['shop-a', 'owner-a'],
      ['shop-b', 'owner-b'],
    ]) {
      await registerAccount(ownerId, `${ownerId}@example.com`, UserRole.SHOP_OWNER, shopId);
      await db.collection(COLLECTIONS.SHOPS).doc(shopId).set({
        ownerId,
        shopName: shopId,
        approvalStatus: ShopApprovalStatus.APPROVED,
        isActive: true,
      });
      demo[shopId] = buildDemoData(shopId, products, NOW);
      for (const customer of demo[shopId].customers) {
        await db
          .collection(COLLECTIONS.CUSTOMERS)
          .doc(customer.id)
          .set({ ...customer, shopId });
      }
      for (const order of demo[shopId].orders) {
        await db.collection(COLLECTIONS.ORDERS).doc(order.id).set({ ...order, shopId });
      }
    }
    app = await createConfiguredExpressApp();
  });

  afterAll(() => jest.restoreAllMocks());

  let cashierUid = '';
  let cashierPassword = '';

  it('lets the owner create a cashier with a username and generated password', async () => {
    const res = await send('post', '/staff', tokenFor('owner-a@example.com'), {
      name: 'Reshma Nair',
      username: 'cashier.reshma',
      staffRole: 'Cashier',
      allowedPages: ['orders', 'analytics'],
    });

    expect(res.status).toBe(201);
    expect(res.body.data.staff.username).toBe('cashier.reshma');
    expect(res.body.data.generatedPassword).toMatch(/^Vg@/);
    cashierUid = res.body.data.staff.uid;
    cashierPassword = res.body.data.generatedPassword;
  });

  it('signs the cashier in by username and shows only assigned pages', async () => {
    const token = tokenFor('cashier.reshma', cashierPassword);
    const me = await get('/auth/me', token);

    expect(me.status).toBe(200);
    expect(me.body.data.user.role).toBe('SHOP_STAFF');
    expect(me.body.data.user.username).toBe('cashier.reshma');
    expect(me.body.data.user.allowedPages).toEqual(['orders', 'analytics']);
    expect(me.body.data.shop.id).toBe('shop-a');
  });

  it('allows assigned pages and blocks everything else for the cashier', async () => {
    const token = tokenFor('cashier.reshma', cashierPassword);

    expect((await get('/orders', token)).status).toBe(200);
    expect((await get('/orders/analytics', token)).status).toBe(200);
    expect((await get('/customers', token)).status).toBe(403);
    expect((await get('/products', token)).status).toBe(403);
    expect((await get('/staff', token)).status).toBe(403);
    expect(
      (
        await send('post', '/staff', token, {
          name: 'Escalate',
          staffRole: 'Admin',
          allowedPages: ['orders'],
        })
      ).status,
    ).toBe(403);
  });

  it('never exposes another shop to the cashier', async () => {
    const token = tokenFor('cashier.reshma', cashierPassword);
    const res = await get('/orders?shopId=shop-b', token);
    expect(res.status).toBe(403);

    const own = await get('/orders?limit=50', token);
    expect(own.body.data.every((o: { shopId: string }) => o.shopId === 'shop-a')).toBe(true);
  });

  it('paginates every purchase exactly once with cursors', async () => {
    const token = tokenFor('cashier.reshma', cashierPassword);
    const seen: string[] = [];
    let cursor: string | null = null;
    let pages = 0;
    do {
      const res: request.Response = await get(
        `/orders?limit=25${cursor ? `&cursor=${cursor}` : ''}`,
        token,
      );
      expect(res.status).toBe(200);
      seen.push(...res.body.data.map((o: { id: string }) => o.id));
      cursor = res.body.pagination.nextCursor;
      pages += 1;
    } while (cursor && pages < 100);

    expect(seen).toHaveLength(demo['shop-a'].orders.length);
    expect(new Set(seen).size).toBe(seen.length);
  });

  it('returns newest purchases first and finds an order by number', async () => {
    const token = tokenFor('cashier.reshma', cashierPassword);
    const list = await get('/orders?limit=10', token);
    const dates: string[] = list.body.data.map((o: { createdAt: string }) => o.createdAt);
    expect([...dates].sort().reverse()).toEqual(dates);

    const target = demo['shop-a'].orders[7];
    const found = await get(`/orders?orderNumber=${target.orderNumber.toLowerCase()}`, token);
    expect(found.body.data).toHaveLength(1);
    expect(found.body.data[0].items.length).toBeGreaterThan(0);
    expect(found.body.data[0].totalAmount).toBeCloseTo(target.totalPaise / 100, 2);
  });

  it('computes analytics from the real order records', async () => {
    const token = tokenFor('cashier.reshma', cashierPassword);
    const res = await get('/orders/analytics?days=30', token);
    const orders = demo['shop-a'].orders;
    const allPaise = orders.reduce((sum, o) => sum + o.totalPaise, 0);
    const a = res.body.data;

    expect(res.status).toBe(200);
    expect(a.rangeDays).toBe(30);
    expect(a.totalOrders).toBe(orders.length);
    expect(a.totalSales).toBeCloseTo(allPaise / 100, 2);
    expect(a.salesSeries).toHaveLength(30);
    const seriesTotal = a.salesSeries.reduce((s: number, p: { amount: number }) => s + p.amount, 0);
    expect(seriesTotal).toBeCloseTo(a.rangeSales, 1);
    expect(a.rangeOrders).toBeGreaterThan(0);
    expect(a.topProducts.length).toBeGreaterThan(0);
    expect(a.topProducts[0].revenue).toBeGreaterThanOrEqual(a.topProducts[1].revenue);
    expect(a.paymentSplit.reduce((s: number, p: { orders: number }) => s + p.orders, 0)).toBe(a.rangeOrders);
    expect(a.totalCustomers).toBe(demo['shop-a'].customers.length);
    expect(a.onlineCustomers).toBe(demo['shop-a'].customers.filter((c) => c.isOnline).length);
  });

  it('applies role edits immediately without a new sign-in', async () => {
    const owner = tokenFor('owner-a@example.com');
    const cashier = tokenFor('cashier.reshma', cashierPassword);

    const edited = await send('patch', `/staff/${cashierUid}`, owner, {
      allowedPages: ['orders', 'customers'],
      staffRole: 'Senior Cashier',
    });
    expect(edited.status).toBe(200);
    expect(edited.body.data.staffRole).toBe('Senior Cashier');

    expect((await get('/customers?limit=5', cashier)).status).toBe(200);
    expect((await get('/orders/analytics', cashier)).status).toBe(403);
  });

  it('lets a customer-page user browse customers with online filter, search and history', async () => {
    const cashier = tokenFor('cashier.reshma', cashierPassword);
    const online = await get('/customers?isOnline=true&limit=50', cashier);
    expect(online.body.data.length).toBeGreaterThan(0);
    expect(online.body.data.every((c: { isOnline: boolean }) => c.isOnline)).toBe(true);

    const offline = await get('/customers?isOnline=false&limit=50', cashier);
    expect(offline.body.data.every((c: { isOnline: boolean }) => !c.isOnline)).toBe(true);
    expect(online.body.data.length + offline.body.data.length).toBe(
      demo['shop-a'].customers.length,
    );

    const search = await get('/customers?search=anjali', cashier);
    expect(search.body.data).toHaveLength(1);
    const customer = search.body.data[0];
    expect(customer.phone).toMatch(/^\+91 /);
    expect(customer.username).toBe('anjali.nair');

    const history: string[] = [];
    let cursor: string | null = null;
    do {
      const page: request.Response = await get(
        `/orders?customerId=${customer.id}&limit=7${cursor ? `&cursor=${cursor}` : ''}`,
        cashier,
      );
      expect(page.status).toBe(200);
      history.push(...page.body.data.map((o: { id: string }) => o.id));
      cursor = page.body.pagination.nextCursor;
    } while (cursor);
    expect(history).toHaveLength(customer.ordersCount);
    expect(new Set(history).size).toBe(history.length);
  });

  it('changes the username and password and signs the old session out', async () => {
    const owner = tokenFor('owner-a@example.com');
    const oldToken = tokenFor('cashier.reshma', cashierPassword);

    const res = await send('patch', `/staff/${cashierUid}`, owner, {
      username: 'reshma.billing',
      password: 'Brand@New123',
    });
    expect(res.status).toBe(200);
    expect(res.body.data.username).toBe('reshma.billing');

    expect((await get('/orders', oldToken)).status).toBe(401);
    expect(auth.signIn(`cashier.reshma@${STAFF_LOGIN_DOMAIN}`, cashierPassword)).toBeNull();

    cashierPassword = 'Brand@New123';
    const fresh = tokenFor('reshma.billing', cashierPassword);
    expect((await get('/orders', fresh)).status).toBe(200);
  });

  it('rejects a taken username and invalid input', async () => {
    const owner = tokenFor('owner-a@example.com');
    await send('post', '/staff', owner, {
      name: 'Second Cashier',
      username: 'second.cashier',
      staffRole: 'Cashier',
      allowedPages: ['orders'],
    });

    const taken = await send('patch', `/staff/${cashierUid}`, owner, {
      username: 'second.cashier',
    });
    expect(taken.status).toBe(409);
    expect(taken.body.errorCode).toBe('USERNAME_TAKEN');

    const badName = await send('post', '/staff', owner, {
      name: 'Bad Name',
      username: 'Has Space',
      staffRole: 'Cashier',
      allowedPages: ['orders'],
    });
    expect(badName.status).toBe(400);

    const badPage = await send('post', '/staff', owner, {
      name: 'Bad Page',
      staffRole: 'Cashier',
      allowedPages: ['staff'],
    });
    expect(badPage.status).toBe(400);
  });

  it('resets the password to a new generated one', async () => {
    const owner = tokenFor('owner-a@example.com');
    const res = await send('post', `/staff/${cashierUid}/reset-password`, owner);
    expect(res.status).toBe(201);
    const next = res.body.data.generatedPassword as string;
    expect(next).toMatch(/^Vg@/);

    expect(auth.signIn(`reshma.billing@${STAFF_LOGIN_DOMAIN}`, cashierPassword)).toBeNull();
    cashierPassword = next;
    expect(tokenFor('reshma.billing', cashierPassword)).toBeTruthy();
  });

  it('stops other owners from managing this shop\'s staff', async () => {
    const otherOwner = tokenFor('owner-b@example.com');
    expect((await send('patch', `/staff/${cashierUid}`, otherOwner, { staffRole: 'X Role' })).status).toBe(403);
    expect((await send('post', `/staff/${cashierUid}/reset-password`, otherOwner)).status).toBe(403);
    expect((await send('delete', `/staff/${cashierUid}`, otherOwner)).status).toBe(403);

    const list = await get('/staff', otherOwner);
    expect(list.body.data).toHaveLength(0);
  });

  it('suspends and then deletes the account', async () => {
    const owner = tokenFor('owner-a@example.com');
    const token = tokenFor('reshma.billing', cashierPassword);

    const suspended = await send('patch', `/staff/${cashierUid}`, owner, {
      accountStatus: 'SUSPENDED',
    });
    expect(suspended.status).toBe(200);
    expect((await get('/orders', token)).status).toBe(401);
    expect(auth.signIn(`reshma.billing@${STAFF_LOGIN_DOMAIN}`, cashierPassword)).toBeNull();

    const removed = await send('delete', `/staff/${cashierUid}`, owner);
    expect(removed.status).toBe(200);
    const list = await get('/staff', owner);
    expect(list.body.data.map((s: { uid: string }) => s.uid)).not.toContain(cashierUid);
  });

  it('keeps shop owners and admins working as before', async () => {
    const owner = tokenFor('owner-a@example.com');
    expect((await get('/orders/analytics', owner)).status).toBe(200);
    expect((await get('/customers', owner)).status).toBe(200);

    const admin = tokenFor('admin@vegham.demo');
    expect((await get('/orders', admin)).status).toBe(400);
    expect((await get('/orders?shopId=shop-b&limit=3', admin)).status).toBe(200);
  });
});
