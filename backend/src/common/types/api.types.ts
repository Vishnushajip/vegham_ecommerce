import {
  AccountStatus,
  ShopPagePermission,
  UserRole,
} from '../constants/domain.constants';
import { AccessScope } from '../constants/permissions';

export interface AssignedRoleSummary {
  id: string;
  name: string;
}

export interface ViewSessionContext {
  shopId: string;
  shopName: string;
  adminUid: string;
  adminName: string;
  expiresAt: string;
}

export interface AuthUser {
  uid: string;
  email: string;
  name: string;
  mobileNumber: string;
  role: UserRole;
  shopId: string | null;
  accountStatus: AccountStatus;
  username?: string | null;
  staffRole?: string | null;
  allowedPages?: ShopPagePermission[];
  scope?: AccessScope;
  permissions?: string[];
  roles?: AssignedRoleSummary[];
  isSuperAdmin?: boolean;
  mustChangePassword?: boolean;
  authTime?: number;
  viewSession?: ViewSessionContext;
}

export interface ApiSuccessResponse<T> {
  success: true;
  data: T;
  message: string;
  pagination?: {
    nextCursor: string | null;
    hasMore: boolean;
  };
}

export interface ApiErrorResponse {
  success: false;
  message: string;
  errorCode: string;
  requestId: string;
}

export interface PaginatedResult<T> {
  items: T[];
  nextCursor: string | null;
  hasMore: boolean;
}
