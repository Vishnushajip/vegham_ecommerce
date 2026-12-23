import { AccountStatus, UserRole } from '../../common/constants/domain.constants';
import { AccessScope } from '../../common/constants/permissions';

export interface RoleRecord {
  id: string;
  scope: AccessScope;
  shopId: string | null;
  name: string;
  description: string;
  permissions: string[];
  isActive: boolean;
  isSystem: boolean;
  isPreset: boolean;
  createdBy: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface RoleResponse extends RoleRecord {
  memberCount: number;
}

export interface MemberResponse {
  uid: string;
  name: string;
  email: string;
  username: string;
  loginEmail: string;
  mobileNumber: string;
  jobTitle: string;
  accountType: UserRole;
  scope: AccessScope;
  shopId: string | null;
  roleIds: string[];
  roles: { id: string; name: string; isActive: boolean }[];
  isSuperAdmin: boolean;
  accountStatus: AccountStatus;
  mustChangePassword: boolean;
  lastLoginAt: string | null;
  createdAt: string;
  updatedAt: string;
}

function asString(value: unknown, fallback = ''): string {
  return typeof value === 'string' ? value : fallback;
}

function asStringArray(value: unknown): string[] {
  return Array.isArray(value) ? value.filter((v): v is string => typeof v === 'string') : [];
}

export function toRoleRecord(id: string, data: Record<string, unknown>): RoleRecord {
  return {
    id,
    scope: data.scope === AccessScope.PLATFORM ? AccessScope.PLATFORM : AccessScope.SHOP,
    shopId: (data.shopId as string | null) ?? null,
    name: asString(data.name),
    description: asString(data.description),
    permissions: asStringArray(data.permissions),
    isActive: data.isActive !== false,
    isSystem: data.isSystem === true,
    isPreset: data.isPreset === true,
    createdBy: (data.createdBy as string | null) ?? null,
    createdAt: asString(data.createdAt),
    updatedAt: asString(data.updatedAt),
  };
}

export { asString, asStringArray };
