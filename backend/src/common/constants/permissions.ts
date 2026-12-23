import { SHOP_PAGE_PERMISSIONS, ShopPagePermission } from './domain.constants';

export enum AccessScope {
  PLATFORM = 'PLATFORM',
  SHOP = 'SHOP',
}

export const PERMISSION_ACTIONS = [
  'view',
  'create',
  'edit',
  'delete',
  'approve',
  'reject',
  'activate',
  'deactivate',
  'export',
  'manage',
] as const;

export type PermissionAction = (typeof PERMISSION_ACTIONS)[number];

export interface PermissionModule {
  key: string;
  label: string;
  description: string;
  actions: readonly PermissionAction[];
  actionLabels?: Partial<Record<PermissionAction, string>>;
}

export const PLATFORM_MODULES: readonly PermissionModule[] = [
  {
    key: 'dashboard',
    label: 'Dashboard',
    description: 'Platform totals, registrations and shop activity.',
    actions: ['view', 'manage'],
    actionLabels: { manage: 'Recalculate totals' },
  },
  {
    key: 'analytics',
    label: 'Analytics',
    description: 'Platform-wide sales, top shops and customers of every business.',
    actions: ['view'],
  },
  {
    key: 'shops',
    label: 'Shop Management',
    description: 'Shop registrations, approvals and store status, including each shop\'s purchases and customers.',
    actions: ['view', 'create', 'edit', 'delete', 'approve', 'reject', 'activate', 'deactivate', 'manage'],
    actionLabels: { manage: 'Open shop accounts and manage owner sign-in' },
  },
  {
    key: 'products',
    label: 'Product Management',
    description: 'Catalogues of every shop on the platform.',
    actions: ['view', 'create', 'edit', 'delete', 'activate', 'deactivate'],
    actionLabels: { activate: 'Mark available', deactivate: 'Mark unavailable' },
  },
  {
    key: 'users',
    label: 'Team Management',
    description: 'Administrator and employee accounts.',
    actions: ['view', 'create', 'edit', 'delete', 'activate', 'deactivate', 'manage'],
    actionLabels: { manage: 'Reset credentials and sessions' },
  },
  {
    key: 'roles',
    label: 'Role Management',
    description: 'Custom roles and their permissions.',
    actions: ['view', 'create', 'edit', 'delete'],
  },
  {
    key: 'audit',
    label: 'Audit Logs',
    description: 'History of sensitive administrative actions.',
    actions: ['view'],
  },
  {
    key: 'settings',
    label: 'Platform Settings',
    description: 'Platform name and support contact details.',
    actions: ['view', 'edit'],
  },
];

export const SHOP_MODULES: readonly PermissionModule[] = [
  {
    key: 'dashboard',
    label: 'Dashboard',
    description: 'Store overview, today\'s sales and recent activity.',
    actions: ['view'],
  },
  {
    key: 'orders',
    label: 'Purchases',
    description: 'Customer purchases and their details.',
    actions: ['view'],
  },
  {
    key: 'products',
    label: 'Product Management',
    description: 'The store catalogue, prices and availability.',
    actions: ['view', 'create', 'edit', 'delete', 'activate', 'deactivate'],
    actionLabels: { activate: 'Mark available', deactivate: 'Mark unavailable' },
  },
  {
    key: 'customers',
    label: 'Customers',
    description: 'Customer profiles and purchase history.',
    actions: ['view'],
  },
  {
    key: 'analytics',
    label: 'Analytics',
    description: 'Sales trends, top products and best customers.',
    actions: ['view'],
  },
  {
    key: 'employees',
    label: 'Employee Management',
    description: 'Employee accounts and their sign-in details.',
    actions: ['view', 'create', 'edit', 'delete', 'activate', 'deactivate', 'manage'],
    actionLabels: { manage: 'Reset credentials and sessions' },
  },
  {
    key: 'roles',
    label: 'Role Management',
    description: 'Custom roles and their permissions.',
    actions: ['view', 'create', 'edit', 'delete'],
  },
  {
    key: 'audit',
    label: 'Activity Log',
    description: 'History of changes made by the team.',
    actions: ['view'],
  },
  {
    key: 'settings',
    label: 'Shop Settings',
    description: 'Shop profile, contact details, photograph and location.',
    actions: ['view', 'edit'],
  },
  {
    key: 'profile',
    label: 'Profile',
    description: 'The employee\'s own profile page.',
    actions: ['view'],
  },
];

export function modulesFor(scope: AccessScope): readonly PermissionModule[] {
  return scope === AccessScope.PLATFORM ? PLATFORM_MODULES : SHOP_MODULES;
}

export function permissionKey(module: string, action: PermissionAction): string {
  return `${module}.${action}`;
}

export function allPermissionsFor(scope: AccessScope): string[] {
  return modulesFor(scope).flatMap((m) => m.actions.map((a) => permissionKey(m.key, a)));
}

const VALID_KEYS: Record<AccessScope, ReadonlySet<string>> = {
  [AccessScope.PLATFORM]: new Set(allPermissionsFor(AccessScope.PLATFORM)),
  [AccessScope.SHOP]: new Set(allPermissionsFor(AccessScope.SHOP)),
};

export function isValidPermission(scope: AccessScope, key: string): boolean {
  return VALID_KEYS[scope].has(key);
}

export function normalizePermissions(scope: AccessScope, keys: readonly string[]): string[] {
  const unique = new Set(keys.filter((key) => isValidPermission(scope, key)));
  return allPermissionsFor(scope).filter((key) => unique.has(key));
}

export const SUPER_ADMIN_ROLE_ID = 'platform_super_admin';
export const SHOP_OWNER_ROLE_ID = 'shop_owner';

export interface PresetRole {
  key: string;
  name: string;
  description: string;
  permissions: string[];
}

function keysExcept(scope: AccessScope, excluded: readonly string[]): string[] {
  return allPermissionsFor(scope).filter((key) => !excluded.includes(key));
}

export const PLATFORM_PRESET_ROLES: readonly PresetRole[] = [
  {
    key: 'admin',
    name: 'Admin',
    description: 'Runs day-to-day platform operations and the team, without changing platform settings.',
    permissions: keysExcept(AccessScope.PLATFORM, ['settings.edit', 'roles.delete', 'shops.delete']),
  },
  {
    key: 'manager',
    name: 'Manager',
    description: 'Reviews shop registrations and oversees shop catalogues.',
    permissions: [
      'dashboard.view',
      'analytics.view',
      'shops.view',
      'shops.edit',
      'shops.approve',
      'shops.reject',
      'shops.activate',
      'shops.deactivate',
      'products.view',
      'products.edit',
      'products.activate',
      'products.deactivate',
      'users.view',
      'audit.view',
    ],
  },
  {
    key: 'support',
    name: 'Support Staff',
    description: 'Looks up shops and catalogues to help shop owners. Read-only.',
    permissions: ['dashboard.view', 'shops.view', 'products.view', 'users.view'],
  },
];

export const SHOP_PRESET_ROLES: readonly PresetRole[] = [
  {
    key: 'shop_admin',
    name: 'Shop Admin',
    description: 'Runs the store on the owner\'s behalf, including the team.',
    permissions: keysExcept(AccessScope.SHOP, ['roles.delete', 'employees.delete']),
  },
  {
    key: 'manager',
    name: 'Shop Manager',
    description: 'Manages products, purchases and customers, and can see the team.',
    permissions: [
      'dashboard.view',
      'orders.view',
      'products.view',
      'products.create',
      'products.edit',
      'products.delete',
      'products.activate',
      'products.deactivate',
      'customers.view',
      'analytics.view',
      'employees.view',
      'audit.view',
      'profile.view',
    ],
  },
  {
    key: 'employee',
    name: 'Employee',
    description: 'Serves customers and looks up purchases.',
    permissions: ['dashboard.view', 'orders.view', 'customers.view', 'profile.view'],
  },
  {
    key: 'product_manager',
    name: 'Product Manager',
    description: 'Keeps the catalogue, prices and availability up to date.',
    permissions: [
      'dashboard.view',
      'products.view',
      'products.create',
      'products.edit',
      'products.delete',
      'products.activate',
      'products.deactivate',
      'profile.view',
    ],
  },
];

const LEGACY_PAGE_PERMISSIONS: Record<ShopPagePermission, string[]> = {
  dashboard: ['dashboard.view'],
  orders: ['orders.view'],
  products: [
    'products.view',
    'products.create',
    'products.edit',
    'products.delete',
    'products.activate',
    'products.deactivate',
  ],
  customers: ['customers.view'],
  analytics: ['analytics.view'],
  profile: ['profile.view'],
  settings: ['settings.view'],
};

export function permissionsFromLegacyPages(pages: readonly string[]): string[] {
  const keys = pages.flatMap(
    (page) => LEGACY_PAGE_PERMISSIONS[page as ShopPagePermission] ?? [],
  );
  return normalizePermissions(AccessScope.SHOP, keys);
}

export function pagesFromPermissions(permissions: readonly string[]): ShopPagePermission[] {
  const set = new Set(permissions);
  return SHOP_PAGE_PERMISSIONS.filter((page) => set.has(`${page}.view`));
}
