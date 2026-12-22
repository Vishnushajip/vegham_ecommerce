import {
  AccountStatus,
  UserRole,
} from '../src/common/constants/domain.constants';
import { AuthUser } from '../src/common/types/api.types';
import { StaffService } from '../src/modules/staff/staff.service';

const owner: AuthUser = {
  uid: 'owner-1',
  email: 'owner@example.com',
  name: 'Owner',
  mobileNumber: '',
  role: UserRole.SHOP_OWNER,
  shopId: 'shop-a',
  accountStatus: AccountStatus.ACTIVE,
};

function build() {
  const docs = new Map<string, Record<string, unknown>>();
  const auth = {
    createUser: jest.fn(async ({ email }: { email: string }) => {
      if (email.startsWith('taken@')) {
        throw { code: 'auth/email-already-exists' };
      }
      return { uid: `uid-${email}` };
    }),
    setCustomUserClaims: jest.fn(async () => undefined),
    updateUser: jest.fn(async () => undefined),
    revokeRefreshTokens: jest.fn(async () => undefined),
    deleteUser: jest.fn(async () => undefined),
  };
  const collection = {
    doc: (id: string) => ({
      set: async (value: Record<string, unknown>) => void docs.set(id, value),
      get: async () => ({
        exists: docs.has(id),
        data: () => docs.get(id),
      }),
      update: async (value: Record<string, unknown>) =>
        void docs.set(id, { ...docs.get(id), ...value }),
      delete: async () => void docs.delete(id),
    }),
  };
  const firebase = {
    auth,
    firestore: { collection: () => collection },
  };
  const audit = { record: jest.fn(async () => undefined) };
  const service = new StaffService(firebase as never, audit as never);
  return { service, auth, docs, audit };
}

describe('StaffService', () => {
  it('creates a username login with a generated password', async () => {
    const { service, auth, docs } = build();
    const result = await service.create(owner, {
      name: 'Reshma Nair',
      username: 'cashier.reshma',
      staffRole: 'Cashier',
      allowedPages: ['orders', 'analytics'],
    });

    expect(auth.createUser).toHaveBeenCalledWith(
      expect.objectContaining({ email: 'cashier.reshma@staff.vegham.app' }),
    );
    expect(result.staff.username).toBe('cashier.reshma');
    expect(result.generatedPassword).toMatch(/^Vg@/);
    const stored = docs.get(result.staff.uid);
    expect(stored?.shopId).toBe('shop-a');
    expect(stored?.allowedPages).toEqual(['orders', 'analytics']);
  });

  it('generates a username when none is given', async () => {
    const { service } = build();
    const result = await service.create(owner, {
      name: 'Anwar Sadath',
      staffRole: 'Store Keeper',
      allowedPages: ['products'],
    });
    expect(result.staff.username).toMatch(/^anwar\.sadath\.[0-9a-f]{3}$/);
  });

  it('rejects a duplicate username', async () => {
    const { service } = build();
    await expect(
      service.create(owner, {
        name: 'Taken',
        username: 'taken',
        staffRole: 'Cashier',
        allowedPages: ['orders'],
      }),
    ).rejects.toMatchObject({ errorCode: 'USERNAME_TAKEN' });
  });

  it('refuses management by staff accounts', async () => {
    const { service } = build();
    const staffCaller: AuthUser = {
      ...owner,
      role: UserRole.SHOP_STAFF,
      allowedPages: ['orders'],
    };
    await expect(
      service.create(staffCaller, {
        name: 'Escalate',
        staffRole: 'Admin',
        allowedPages: ['orders'],
      }),
    ).rejects.toMatchObject({ errorCode: 'FORBIDDEN' });
  });

  it('changes username and password and revokes sessions', async () => {
    const { service, auth, docs } = build();
    const created = await service.create(owner, {
      name: 'Reshma Nair',
      username: 'cashier.reshma',
      staffRole: 'Cashier',
      allowedPages: ['orders'],
    });
    const updated = await service.update(created.staff.uid, owner, {
      username: 'reshma.billing',
      password: 'NewPassw0rd!',
      allowedPages: ['orders', 'analytics', 'customers'],
    });

    expect(auth.updateUser).toHaveBeenCalledWith(
      created.staff.uid,
      expect.objectContaining({
        email: 'reshma.billing@staff.vegham.app',
        password: 'NewPassw0rd!',
      }),
    );
    expect(auth.revokeRefreshTokens).toHaveBeenCalledWith(created.staff.uid);
    expect(updated.username).toBe('reshma.billing');
    expect(docs.get(created.staff.uid)?.allowedPages).toEqual([
      'orders',
      'analytics',
      'customers',
    ]);
  });

  it('blocks owners from touching another shop\'s staff', async () => {
    const { service, docs } = build();
    docs.set('other-staff', {
      role: UserRole.SHOP_STAFF,
      shopId: 'shop-b',
      allowedPages: ['orders'],
    });
    await expect(service.remove('other-staff', owner)).rejects.toMatchObject({
      errorCode: 'FORBIDDEN',
    });
    await expect(
      service.resetPassword('other-staff', owner),
    ).rejects.toMatchObject({ errorCode: 'FORBIDDEN' });
  });

  it('deletes the login and profile on remove', async () => {
    const { service, auth, docs } = build();
    const created = await service.create(owner, {
      name: 'Temp Worker',
      username: 'temp.worker',
      staffRole: 'Cashier',
      allowedPages: ['orders'],
    });
    await service.remove(created.staff.uid, owner);
    expect(auth.deleteUser).toHaveBeenCalledWith(created.staff.uid);
    expect(docs.has(created.staff.uid)).toBe(false);
  });
});
