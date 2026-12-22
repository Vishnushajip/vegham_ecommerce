import {
  AccountStatus,
  UserRole,
} from '../src/common/constants/domain.constants';
import { AuthUser } from '../src/common/types/api.types';
import {
  resolveOwnerShopScope,
  resolveShopScope,
} from '../src/common/utils/shop-access';

const baseUser: AuthUser = {
  uid: 'u1',
  email: 'u1@example.com',
  name: 'User',
  mobileNumber: '',
  role: UserRole.SHOP_OWNER,
  shopId: 'shop-a',
  accountStatus: AccountStatus.ACTIVE,
};

const staff = (allowedPages: AuthUser['allowedPages']): AuthUser => ({
  ...baseUser,
  role: UserRole.SHOP_STAFF,
  allowedPages,
});

describe('resolveShopScope', () => {
  it('lets an owner access their own shop only', () => {
    expect(resolveShopScope(baseUser, ['orders'])).toBe('shop-a');
    expect(() => resolveShopScope(baseUser, ['orders'], 'shop-b')).toThrow();
  });

  it('requires an explicit shop for admins', () => {
    const admin = { ...baseUser, role: UserRole.ADMIN, shopId: null };
    expect(() => resolveShopScope(admin, ['orders'])).toThrow();
    expect(resolveShopScope(admin, ['orders'], 'shop-z')).toBe('shop-z');
  });

  it('allows staff only on assigned pages', () => {
    const cashier = staff(['orders', 'analytics']);
    expect(resolveShopScope(cashier, ['orders'])).toBe('shop-a');
    expect(resolveShopScope(cashier, ['dashboard', 'analytics'])).toBe('shop-a');
    expect(() => resolveShopScope(cashier, ['customers'])).toThrow();
    expect(() => resolveShopScope(cashier, ['products'])).toThrow();
  });

  it('does not let dashboard access leak into customers', () => {
    expect(() => resolveShopScope(staff(['dashboard']), ['customers'])).toThrow();
  });

  it('blocks staff from owner-only management even with every page', () => {
    const everything = staff([
      'dashboard',
      'orders',
      'products',
      'customers',
      'analytics',
      'profile',
      'settings',
    ]);
    expect(() => resolveOwnerShopScope(everything)).toThrow();
    expect(resolveOwnerShopScope(baseUser)).toBe('shop-a');
  });
});
