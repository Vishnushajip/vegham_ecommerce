import {
  AccountStatus,
  ShopPagePermission,
  UserRole,
} from '../constants/domain.constants';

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
