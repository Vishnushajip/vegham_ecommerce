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
  PASSWORD_POLICY_PATTERN,
  STAFF_LOGIN_DOMAIN,
  ShopApprovalStatus,
  UserRole,
} from '../src/common/constants/domain.constants';
import { FirebaseAdminService } from '../src/infrastructure/firebase/firebase-admin.service';
import { FakeAuth, FakeFirestore } from './support/fake-firebase';

const PASSWORD = 'Owner@12345';
const NEW_PASSWORD = 'Fresh#Pass2026';

describe('Role-based access control end to end', () => {
  let app: Express;
  const db = new FakeFirestore();
  const auth = new FakeAuth();

  const login = (identifier: string, password = PASSWORD): string => {
    const email = identifier.includes('@') ? identifier : `${identifier}@${STAFF_LOGIN_DOMAIN}`;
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
    const req = request(app)[method](`/api/v1${path}`).set('Authorization', `Bearer ${token}`);
    return body ? req.send(body) : req;
  };

  async function account(uid: string, email: string, role: UserRole, shopId: string | null) {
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

  async function activate(username: string, temporaryPassword: string): Promise<string> {
    const first = login(username, temporaryPassword);
    const changed = await send('post', '/auth/change-password', first, {
      newPassword: NEW_PASSWORD,
    });
    expect(changed.status).toBe(201);
    return login(username, NEW_PASSWORD);
  }

  const owner = () => login('owner-a@example.com');
  const otherOwner = () => login('owner-b@example.com');
  const admin = () => login('admin@vegham.demo');

  beforeAll(async () => {
    jest.spyOn(FirebaseAdminService.prototype, 'onModuleInit').mockImplementation(() => undefined);
    jest.spyOn(FirebaseAdminService.prototype, 'auth', 'get').mockReturnValue(auth as never);
    jest.spyOn(FirebaseAdminService.prototype, 'firestore', 'get').mockReturnValue(db as never);

    await account('admin-1', 'admin@vegham.demo', UserRole.ADMIN, null);
    for (const [shopId, ownerId] of [
      ['shop-a', 'owner-a'],
      ['shop-b', 'owner-b'],
    ]) {
      await account(ownerId, `${ownerId}@example.com`, UserRole.SHOP_OWNER, shopId);
      await db.collection(COLLECTIONS.SHOPS).doc(shopId).set({
        ownerId,
        shopName: shopId,
        approvalStatus: ShopApprovalStatus.APPROVED,
        isActive: true,
        createdAt: new Date().toISOString(),
      });
    }
    await db.collection(COLLECTIONS.SHOPS).doc('shop-pending').set({
      ownerId: 'nobody',
      shopName: 'Pending shop',
      approvalStatus: ShopApprovalStatus.PENDING,
      isActive: false,
      createdAt: new Date().toISOString(),
    });
    app = await createConfiguredExpressApp();
  });

  afterAll(() => jest.restoreAllMocks());

  let cashierRoleId = '';
  let memberUid = '';
  let memberUsername = '';
  let memberPassword = NEW_PASSWORD;

  describe('shop portal', () => {
    it('serves the permission catalogue for the shop scope only', async () => {
      const res = await get('/iam/catalog', owner());
      expect(res.status).toBe(200);
      expect(res.body.data.scope).toBe('SHOP');
      const keys = res.body.data.modules.map((m: { key: string }) => m.key);
      expect(keys).toEqual(
        expect.arrayContaining(['dashboard', 'products', 'employees', 'roles', 'settings']),
      );
      expect(keys).not.toContain('shops');
    });

    it('lists the protected owner role and seeds preset roles exactly once', async () => {
      const first = await get('/iam/roles', owner());
      const second = await get('/iam/roles', owner());
      expect(first.status).toBe(200);
      const names = first.body.data.map((r: { name: string }) => r.name);
      expect(names[0]).toBe('Shop Owner');
      expect(names).toEqual(
        expect.arrayContaining(['Shop Admin', 'Shop Manager', 'Employee', 'Product Manager']),
      );
      expect(second.body.data).toHaveLength(first.body.data.length);
      expect(first.body.data[0].isSystem).toBe(true);
      expect(first.body.data[0].memberCount).toBe(1);
    });

    it('protects the owner role from changes', async () => {
      const res = await send('patch', '/iam/roles/shop_owner', owner(), { name: 'Boss' });
      expect(res.status).toBe(403);
      expect(res.body.errorCode).toBe('ROLE_PROTECTED');
      const del = await send('post', '/iam/roles/shop_owner/delete', owner(), {});
      expect(del.status).toBe(403);
    });

    it('creates a custom role and rejects unknown or platform permissions', async () => {
      const bad = await send('post', '/iam/roles', owner(), {
        name: 'Escalator',
        permissions: ['shops.approve'],
      });
      expect(bad.status).toBe(400);
      expect(bad.body.errorCode).toBe('INVALID_PERMISSION');

      const res = await send('post', '/iam/roles', owner(), {
        name: 'Cashier',
        description: 'Billing counter',
        permissions: ['orders.view', 'customers.view', 'dashboard.view'],
      });
      expect(res.status).toBe(201);
      cashierRoleId = res.body.data.id;

      const dup = await send('post', '/iam/roles', owner(), {
        name: 'cashier',
        permissions: ['orders.view'],
      });
      expect(dup.status).toBe(409);
    });

    it('creates an employee with generated credentials shown only once', async () => {
      const res = await send('post', '/iam/members', owner(), {
        name: 'Reshma Nair',
        mobileNumber: '+919876543210',
        email: 'reshma@example.com',
        roleIds: [cashierRoleId],
      });
      expect(res.status).toBe(201);
      const { member, credentials } = res.body.data;
      memberUid = member.uid;
      memberUsername = credentials.username;
      expect(credentials.username).toMatch(/^reshma\.nair\.[0-9a-f]{3}$/);
      expect(credentials.temporaryPassword).toMatch(PASSWORD_POLICY_PATTERN);
      expect(member.mustChangePassword).toBe(true);
      expect(member.roles).toEqual([{ id: cashierRoleId, name: 'Cashier', isActive: true }]);

      const fetched = await get(`/iam/members/${memberUid}`, owner());
      expect(JSON.stringify(fetched.body)).not.toContain(credentials.temporaryPassword);
      const stored = (await db.collection(COLLECTIONS.USERS).doc(memberUid).get()).data();
      expect(JSON.stringify(stored)).not.toContain(credentials.temporaryPassword);

      memberPassword = credentials.temporaryPassword;
    });

    it('forces a password change on first sign-in', async () => {
      const token = login(memberUsername, memberPassword);
      const me = await get('/auth/me', token);
      expect(me.status).toBe(200);
      expect(me.body.data.user.mustChangePassword).toBe(true);
      expect(me.body.data.user.permissions).toEqual(
        expect.arrayContaining(['orders.view', 'customers.view']),
      );

      const blocked = await get('/orders', token);
      expect(blocked.status).toBe(403);
      expect(blocked.body.errorCode).toBe('PASSWORD_CHANGE_REQUIRED');

      const weak = await send('post', '/auth/change-password', token, { newPassword: 'short' });
      expect(weak.status).toBe(400);

      const fresh = await activate(memberUsername, memberPassword);
      memberPassword = NEW_PASSWORD;
      expect((await get('/orders', token)).status).toBe(401);
      expect((await get('/orders', fresh)).status).toBe(200);
      const me2 = await get('/auth/me', fresh);
      expect(me2.body.data.user.mustChangePassword).toBe(false);
    });

    it('allows only modules the role grants', async () => {
      const token = login(memberUsername, memberPassword);
      expect((await get('/orders', token)).status).toBe(200);
      expect((await get('/customers', token)).status).toBe(200);
      expect((await get('/orders/analytics', token)).status).toBe(200);
      expect((await get('/products', token)).status).toBe(200);
      expect((await send('post', '/products', token, { name: 'X' })).status).toBe(403);
      expect((await get('/iam/roles', token)).status).toBe(403);
      expect((await get('/iam/members', token)).status).toBe(403);
      expect((await get('/audit-logs', token)).status).toBe(403);
      expect((await send('patch', '/shops/shop-a', token, { shopName: 'Hijack' })).status).toBe(403);
      expect((await get('/dashboard', token)).status).toBe(403);
    });

    it('applies permission edits to an active session immediately', async () => {
      const token = login(memberUsername, memberPassword);
      const edited = await send('patch', `/iam/roles/${cashierRoleId}`, owner(), {
        permissions: ['orders.view', 'analytics.view'],
      });
      expect(edited.status).toBe(200);
      expect((await get('/customers', token)).status).toBe(403);
      expect((await get('/orders/analytics', token)).status).toBe(200);

      const me = await get('/auth/me', token);
      expect(me.body.data.user.permissions).toEqual(['orders.view', 'analytics.view']);
      expect(me.body.data.user.allowedPages).toEqual(['orders', 'analytics']);
    });

    it('drops access when a role is deactivated and restores it on activation', async () => {
      const token = login(memberUsername, memberPassword);
      await send('patch', `/iam/roles/${cashierRoleId}`, owner(), { isActive: false });
      expect((await get('/orders', token)).status).toBe(403);
      const assign = await send('patch', `/iam/members/${memberUid}`, owner(), {
        roleIds: [cashierRoleId],
      });
      expect(assign.status).toBe(400);
      expect(assign.body.errorCode).toBe('ROLE_INACTIVE');
      await send('patch', `/iam/roles/${cashierRoleId}`, owner(), { isActive: true });
      expect((await get('/orders', token)).status).toBe(200);
    });

    it('assigns, changes and unassigns roles without a new account', async () => {
      const token = login(memberUsername, memberPassword);
      const usersBefore = (await db.collection(COLLECTIONS.USERS).get()).size;

      const both = await send('patch', `/iam/members/${memberUid}`, owner(), {
        roleIds: [cashierRoleId, 'shop_shop-a_product_manager'],
      });
      expect(both.status).toBe(200);
      expect((await send('patch', '/products/none/availability', token, { isAvailable: false })).status).not.toBe(403);

      const none = await send('patch', `/iam/members/${memberUid}`, owner(), { roleIds: [] });
      expect(none.status).toBe(200);
      expect((await get('/orders', token)).status).toBe(403);
      expect((await get('/products', token)).status).toBe(403);
      expect((await get('/auth/me', token)).body.data.user.permissions).toEqual([]);

      await send('patch', `/iam/members/${memberUid}`, owner(), { roleIds: [cashierRoleId] });
      expect((await db.collection(COLLECTIONS.USERS).get()).size).toBe(usersBefore);
    });

    describe('privilege escalation', () => {
      let supervisorToken = '';
      let supervisorUid = '';

      beforeAll(async () => {
        const role = await send('post', '/iam/roles', owner(), {
          name: 'Supervisor',
          permissions: [
            'orders.view',
            'employees.view',
            'employees.create',
            'employees.edit',
            'employees.manage',
            'roles.view',
            'roles.create',
          ],
        });
        const created = await send('post', '/iam/members', owner(), {
          name: 'Supervisor Sam',
          username: 'sam.supervisor',
          roleIds: [role.body.data.id],
        });
        supervisorUid = created.body.data.member.uid;
        supervisorToken = await activate('sam.supervisor', created.body.data.credentials.temporaryPassword);
      });

      it('cannot grant permissions it does not hold', async () => {
        const res = await send('post', '/iam/roles', supervisorToken, {
          name: 'Product Boss',
          permissions: ['products.delete'],
        });
        expect(res.status).toBe(403);

        const ok = await send('post', '/iam/roles', supervisorToken, {
          name: 'Viewer',
          permissions: ['orders.view'],
        });
        expect(ok.status).toBe(201);
      });

      it('cannot assign a role more powerful than itself', async () => {
        const res = await send('post', '/iam/members', supervisorToken, {
          name: 'Sneaky Admin',
          roleIds: ['shop_shop-a_shop_admin'],
        });
        expect(res.status).toBe(403);
        const ownerRole = await send('post', '/iam/members', supervisorToken, {
          name: 'Sneaky Owner',
          roleIds: ['shop_owner'],
        });
        expect(ownerRole.status).toBe(403);
      });

      it('cannot change its own access, the owner, or someone with more access', async () => {
        expect(
          (await send('patch', `/iam/members/${supervisorUid}`, supervisorToken, { roleIds: [] })).status,
        ).toBe(403);
        expect(
          (await send('post', '/iam/members/owner-a/reset-password', supervisorToken)).status,
        ).toBe(403);

        const pm = await send('post', '/iam/members', owner(), {
          name: 'Priya PM',
          roleIds: ['shop_shop-a_product_manager'],
        });
        const res = await send('post', `/iam/members/${pm.body.data.member.uid}/reset-password`, supervisorToken);
        expect(res.status).toBe(403);
      });

      it('cannot deactivate or delete without those permissions', async () => {
        expect(
          (await send('patch', `/iam/members/${memberUid}`, supervisorToken, { accountStatus: 'SUSPENDED' })).status,
        ).toBe(403);
        expect((await send('delete', `/iam/members/${memberUid}`, supervisorToken)).status).toBe(403);
      });
    });

    it('isolates every shop\'s roles and members', async () => {
      const b = otherOwner();
      expect((await get(`/iam/members/${memberUid}`, b)).status).toBe(404);
      expect((await get(`/iam/roles/${cashierRoleId}`, b)).status).toBe(404);
      expect((await send('patch', `/iam/members/${memberUid}`, b, { name: 'Stolen' })).status).toBe(404);

      const leak = await send('post', '/iam/members', b, {
        name: 'Cross Shop',
        roleIds: [cashierRoleId],
      });
      expect(leak.status).toBe(404);

      const list = await get('/iam/members', b);
      expect(list.body.data.map((m: { uid: string }) => m.uid)).toEqual(['owner-b']);
      const memberToken = login(memberUsername, memberPassword);
      expect((await get('/orders?shopId=shop-b', memberToken)).status).toBe(403);
    });

    it('changes the username and rejects a taken one', async () => {
      const taken = await send('patch', `/iam/members/${memberUid}`, owner(), {
        username: 'sam.supervisor',
      });
      expect(taken.status).toBe(409);

      const old = login(memberUsername, memberPassword);
      const res = await send('patch', `/iam/members/${memberUid}`, owner(), {
        username: 'reshma.billing',
      });
      expect(res.status).toBe(200);
      expect(res.body.data.username).toBe('reshma.billing');
      expect((await get('/orders', old)).status).toBe(401);
      expect(auth.signIn(`${memberUsername}@${STAFF_LOGIN_DOMAIN}`, memberPassword)).toBeNull();
      memberUsername = 'reshma.billing';
      expect((await get('/orders', login(memberUsername, memberPassword))).status).toBe(200);
    });

    it('resets the password and requires a change again', async () => {
      const res = await send('post', `/iam/members/${memberUid}/reset-password`, owner());
      expect(res.status).toBe(201);
      const temp = res.body.data.temporaryPassword;
      expect(auth.signIn(`${memberUsername}@${STAFF_LOGIN_DOMAIN}`, memberPassword)).toBeNull();
      const token = login(memberUsername, temp);
      expect((await get('/orders', token)).body.errorCode).toBe('PASSWORD_CHANGE_REQUIRED');
      await activate(memberUsername, temp);
      memberPassword = NEW_PASSWORD;
    });

    it('revokes sessions on demand', async () => {
      const token = login(memberUsername, memberPassword);
      expect((await send('post', `/iam/members/${memberUid}/revoke-sessions`, owner())).status).toBe(201);
      expect((await get('/orders', token)).status).toBe(401);
    });

    it('deactivates and reactivates the account', async () => {
      const token = login(memberUsername, memberPassword);
      const off = await send('patch', `/iam/members/${memberUid}`, owner(), {
        accountStatus: 'SUSPENDED',
      });
      expect(off.status).toBe(200);
      expect((await get('/orders', token)).status).toBe(401);
      expect(auth.signIn(`${memberUsername}@${STAFF_LOGIN_DOMAIN}`, memberPassword)).toBeNull();

      await send('patch', `/iam/members/${memberUid}`, owner(), { accountStatus: 'ACTIVE' });
      expect((await get('/orders', login(memberUsername, memberPassword))).status).toBe(200);
    });

    it('duplicates a role and deletes roles safely', async () => {
      const copy = await send('post', `/iam/roles/${cashierRoleId}/duplicate`, owner(), {});
      expect(copy.status).toBe(201);
      expect(copy.body.data.name).toBe('Cashier copy');
      expect(copy.body.data.permissions).toEqual(['orders.view', 'analytics.view']);

      const inUse = await send('post', `/iam/roles/${cashierRoleId}/delete`, owner(), {});
      expect(inUse.status).toBe(409);
      expect(inUse.body.errorCode).toBe('ROLE_IN_USE');

      const members = await get(`/iam/roles/${cashierRoleId}/members`, owner());
      expect(members.body.data.map((m: { uid: string }) => m.uid)).toContain(memberUid);

      const moved = await send('post', `/iam/roles/${cashierRoleId}/delete`, owner(), {
        reassignToRoleId: copy.body.data.id,
      });
      expect(moved.status).toBe(201);
      expect(moved.body.data.affectedMembers).toBe(1);
      const token = login(memberUsername, memberPassword);
      expect((await get('/orders', token)).status).toBe(200);

      const dropped = await send('post', `/iam/roles/${copy.body.data.id}/delete`, owner(), {
        removeFromMembers: true,
      });
      expect(dropped.status).toBe(201);
      expect((await get('/orders', token)).status).toBe(403);
    });

    it('records audit entries per shop without secrets', async () => {
      const res = await get('/audit-logs?limit=50', owner());
      expect(res.status).toBe(200);
      const actions = res.body.data.map((e: { action: string }) => e.action);
      expect(actions).toEqual(
        expect.arrayContaining([
          'ROLE_CREATED',
          'ROLE_UPDATED',
          'ROLE_DEACTIVATED',
          'ROLE_DELETED',
          'MEMBER_CREATED',
          'MEMBER_ROLES_CHANGED',
          'MEMBER_USERNAME_CHANGED',
          'MEMBER_PASSWORD_RESET',
          'MEMBER_DEACTIVATED',
          'MEMBER_ACTIVATED',
          'MEMBER_SESSIONS_REVOKED',
          'PASSWORD_CHANGED',
        ]),
      );
      expect(res.body.data.every((e: { shopId: string }) => e.shopId === 'shop-a')).toBe(true);
      expect(JSON.stringify(res.body.data)).not.toMatch(/Fresh#Pass2026|temporaryPassword/);

      const other = await get('/audit-logs', otherOwner());
      expect(other.body.data.every((e: { shopId: string }) => e.shopId === 'shop-b')).toBe(true);
      expect((await get('/audit-logs?shopId=shop-a', otherOwner())).status).toBe(403);

      const page1 = await get('/audit-logs?limit=5', owner());
      const page2 = await get(`/audit-logs?limit=5&cursor=${page1.body.pagination.nextCursor}`, owner());
      const ids = [...page1.body.data, ...page2.body.data].map((e: { id: string }) => e.id);
      expect(new Set(ids).size).toBe(10);
    });

    it('deletes an employee and its sign-in account', async () => {
      const res = await send('delete', `/iam/members/${memberUid}`, owner());
      expect(res.status).toBe(200);
      expect(auth.signIn(`${memberUsername}@${STAFF_LOGIN_DOMAIN}`, memberPassword)).toBeNull();
      expect((await get(`/iam/members/${memberUid}`, owner())).status).toBe(404);
    });
  });

  describe('admin portal', () => {
    let opsRoleId = '';
    let opsToken = '';
    let superUid = '';

    it('treats existing administrators as Super Admin', async () => {
      const me = await get('/auth/me', admin());
      expect(me.body.data.user.isSuperAdmin).toBe(true);
      expect(me.body.data.user.roles).toEqual([{ id: 'platform_super_admin', name: 'Super Admin' }]);
      const roles = await get('/iam/roles', admin());
      expect(roles.body.data.map((r: { name: string }) => r.name)).toEqual(
        expect.arrayContaining(['Super Admin', 'Admin', 'Manager', 'Support Staff']),
      );
    });

    it('creates a custom role and an administrator who can only use it', async () => {
      const role = await send('post', '/iam/roles', admin(), {
        name: 'Ops Reviewer',
        permissions: ['shops.view', 'shops.approve', 'users.view'],
      });
      expect(role.status).toBe(201);
      opsRoleId = role.body.data.id;

      const created = await send('post', '/iam/members', admin(), {
        name: 'Ops Olivia',
        username: 'olivia.ops',
        roleIds: [opsRoleId],
      });
      expect(created.status).toBe(201);
      expect(created.body.data.member.accountType).toBe('ADMIN');
      opsToken = await activate('olivia.ops', created.body.data.credentials.temporaryPassword);

      expect((await get('/shops', opsToken)).status).toBe(200);
      expect((await send('patch', '/shops/shop-pending/approve', opsToken)).status).toBe(200);
      expect((await send('patch', '/shops/shop-a/reject', opsToken, { reason: 'x' })).status).toBe(403);
      expect((await send('patch', '/shops/shop-a/active', opsToken, { isActive: false })).status).toBe(403);
      expect((await get('/dashboard', opsToken)).status).toBe(403);
      expect((await get('/iam/members', opsToken)).status).toBe(200);
      expect((await get('/iam/roles/' + opsRoleId, opsToken)).status).toBe(403);
      expect(
        (await send('post', '/iam/members', opsToken, { name: 'Nope', roleIds: [] })).status,
      ).toBe(403);
      expect((await get('/platform-settings', opsToken)).status).toBe(403);
    });

    it('never lets shop users into platform endpoints', async () => {
      expect((await get('/shops', owner())).status).toBe(403);
      expect((await get('/dashboard', owner())).status).toBe(403);
      expect((await get('/platform-settings', owner())).status).toBe(403);
      expect((await send('patch', '/shops/shop-b/approve', owner())).status).toBe(403);
    });

    it('reserves the Super Admin role for Super Admins', async () => {
      const editor = await send('post', '/iam/roles', admin(), {
        name: 'Team Lead',
        permissions: ['users.view', 'users.create', 'users.edit', 'users.manage', 'roles.view'],
      });
      const lead = await send('post', '/iam/members', admin(), {
        name: 'Lead Leo',
        username: 'leo.lead',
        roleIds: [editor.body.data.id],
      });
      const leadToken = await activate('leo.lead', lead.body.data.credentials.temporaryPassword);

      const res = await send('post', '/iam/members', leadToken, {
        name: 'Wannabe',
        roleIds: ['platform_super_admin'],
      });
      expect(res.status).toBe(403);
      expect((await send('post', '/iam/members/admin-1/reset-password', leadToken)).status).toBe(403);

      const sa = await send('post', '/iam/members', admin(), {
        name: 'Second Super',
        username: 'super.two',
        roleIds: ['platform_super_admin'],
      });
      expect(sa.status).toBe(201);
      superUid = sa.body.data.member.uid;
      expect(sa.body.data.member.isSuperAdmin).toBe(true);
    });

    it('keeps at least one active Super Admin', async () => {
      const superToken = await activate('super.two', (
        await send('post', `/iam/members/${superUid}/reset-password`, admin())
      ).body.data.temporaryPassword);
      const off = await send('patch', '/iam/members/admin-1', superToken, {
        accountStatus: 'SUSPENDED',
      });
      expect(off.status).toBe(200);
      const self = await send('patch', `/iam/members/${superUid}`, superToken, {
        accountStatus: 'SUSPENDED',
      });
      expect(self.status).toBe(403);
      await send('patch', '/iam/members/admin-1', superToken, { accountStatus: 'ACTIVE' });
      expect((await get('/auth/me', admin())).status).toBe(200);
    });

    it('persists platform settings and exposes only support details to shops', async () => {
      const bad = await send('patch', '/platform-settings', admin(), { supportEmail: 'nope' });
      expect(bad.status).toBe(400);
      const saved = await send('patch', '/platform-settings', admin(), {
        platformName: 'Vegham',
        supportEmail: 'help@vegham.app',
        supportPhone: '+919000000000',
      });
      expect(saved.status).toBe(200);
      expect((await get('/platform-settings', admin())).body.data.supportEmail).toBe('help@vegham.app');
      const support = await get('/platform-settings/support', owner());
      expect(support.body.data).toEqual({
        platformName: 'Vegham',
        supportEmail: 'help@vegham.app',
        supportPhone: '+919000000000',
      });
    });

    it('lets an admin read every shop\'s audit entries', async () => {
      const res = await get('/audit-logs?limit=50', admin());
      const shops = new Set(res.body.data.map((e: { shopId: string | null }) => e.shopId));
      expect(shops.has(null)).toBe(true);
      expect(res.body.data.some((e: { action: string }) => e.action === 'PLATFORM_SETTINGS_UPDATED')).toBe(true);
    });
  });

  describe('own account', () => {
    it('updates the profile and preferences persistently', async () => {
      const res = await send('patch', '/auth/me', owner(), { name: 'Owner A', mobileNumber: '98765 43210' });
      expect(res.status).toBe(200);
      expect(res.body.data.user.name).toBe('Owner A');
      await send('patch', '/auth/me/preferences', owner(), { sidebarCollapsed: true });
      const me = await get('/auth/me', owner());
      expect(me.body.data.user.mobileNumber).toBe('9876543210');
      expect(me.body.data.user.preferences).toEqual({ sidebarCollapsed: true, reduceMotion: false });
    });

    it('records sign-ins and signs out of every device', async () => {
      const token = owner();
      const session = await send('post', '/auth/session', token);
      expect(session.status).toBe(201);
      expect((await get('/auth/me', token)).body.data.user.lastLoginAt).toBe(session.body.data.lastLoginAt);
      await send('post', '/auth/logout', token);
      expect((await get('/auth/me', token)).status).toBe(401);
    });
  });
});
