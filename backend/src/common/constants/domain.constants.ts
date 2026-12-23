export enum UserRole {
  ADMIN = 'ADMIN',
  SHOP_OWNER = 'SHOP_OWNER',
  SHOP_STAFF = 'SHOP_STAFF',
}

export const SHOP_PAGE_PERMISSIONS = [
  'dashboard',
  'orders',
  'products',
  'customers',
  'analytics',
  'profile',
  'settings',
] as const;

export type ShopPagePermission = (typeof SHOP_PAGE_PERMISSIONS)[number];

export enum AccountStatus {
  ACTIVE = 'ACTIVE',
  SUSPENDED = 'SUSPENDED',
}

export enum ShopApprovalStatus {
  PENDING = 'PENDING',
  APPROVED = 'APPROVED',
  REJECTED = 'REJECTED',
}

export enum DeliveryZone {
  ZONE_1 = 'Zone 1',
  ZONE_2 = 'Zone 2',
  ZONE_3 = 'Zone 3',
  ZONE_4 = 'Zone 4',
  ZONE_5 = 'Zone 5',
  ZONE_6 = 'Zone 6',
}

export enum ProductUnit {
  KILOGRAM = 'kg',
  GRAM = 'gram',
  LITRE = 'litre',
  MILLILITRE = 'ml',
  PIECE = 'piece',
  PACK = 'pack',
  DOZEN = 'dozen',
}

export const DELIVERY_ZONES = Object.values(DeliveryZone);
export const PRODUCT_UNITS = Object.values(ProductUnit);

export const COLLECTIONS = {
  USERS: 'users',
  SHOPS: 'shops',
  PRODUCTS: 'products',
  CATEGORIES: 'categories',
  CUSTOMERS: 'customers',
  ORDERS: 'orders',
  DASHBOARD_STATS: 'dashboard_stats',
  AUDIT_LOGS: 'audit_logs',
  ROLES: 'roles',
  IAM_META: 'iam_meta',
  PLATFORM_SETTINGS: 'platform_settings',
  SHOP_VIEW_SESSIONS: 'shop_view_sessions',
} as const;

export const VIEW_SESSION_TTL_MINUTES = 30;
export const VIEW_SESSION_HEADER = 'x-view-session';

export const STAFF_LOGIN_DOMAIN = 'staff.vegham.app';
export const STAFF_USERNAME_PATTERN = /^[a-z0-9][a-z0-9._-]{2,29}$/;
export const PASSWORD_POLICY_PATTERN =
  /^(?=.*[a-z])(?=.*[A-Z])(?=.*\d)(?=.*[^A-Za-z0-9]).{10,64}$/;
export const PASSWORD_POLICY_MESSAGE =
  'Password must be 10-64 characters with upper and lower case letters, a number and a symbol.';
export const RECENT_SIGN_IN_SECONDS = 5 * 60;
export const SHOP_UTC_OFFSET_MINUTES = 330;
export const ANALYTICS_RANGE_DAYS = [7, 30, 90] as const;
export const DASHBOARD_SUMMARY_DOC = 'summary';
export const DEFAULT_PAGE_LIMIT = 20;
export const MAX_PAGE_LIMIT = 50;
export const MAX_UPLOAD_BYTES = 5 * 1024 * 1024;
export const ALLOWED_IMAGE_MIME_TYPES = [
  'image/jpeg',
  'image/png',
  'image/webp',
] as const;

export const STORED_IMAGE_PATH_PATTERN =
  /^(shops|products)\/[A-Za-z0-9_-]{1,64}\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.(jpg|png|webp)$/;
