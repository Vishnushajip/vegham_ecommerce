import { Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { COLLECTIONS, UserRole } from '../../common/constants/domain.constants';
import {
  AccessScope,
  allPermissionsFor,
  normalizePermissions,
  pagesFromPermissions,
  permissionsFromLegacyPages,
  SHOP_OWNER_ROLE_ID,
  SUPER_ADMIN_ROLE_ID,
} from '../../common/constants/permissions';
import { AssignedRoleSummary, AuthUser } from '../../common/types/api.types';
import { RoleRecord, toRoleRecord } from './iam.records';

export interface ResolvedAccess {
  scope: AccessScope;
  permissions: string[];
  roles: AssignedRoleSummary[];
  isSuperAdmin: boolean;
  allowedPages: AuthUser['allowedPages'];
}

export const SUPER_ADMIN_ROLE_NAME = 'Super Admin';
export const SHOP_OWNER_ROLE_NAME = 'Shop Owner';

@Injectable()
export class AccessResolverService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  async loadRoles(ids: readonly string[]): Promise<Map<string, RoleRecord>> {
    const unique = [...new Set(ids)].filter(
      (id) => id !== SUPER_ADMIN_ROLE_ID && id !== SHOP_OWNER_ROLE_ID,
    );
    const roles = this.firebase.firestore.collection(COLLECTIONS.ROLES);
    const docs = await Promise.all(unique.map((id) => roles.doc(id).get()));
    const result = new Map<string, RoleRecord>();
    for (const doc of docs) {
      if (doc.exists) {
        result.set(doc.id, toRoleRecord(doc.id, doc.data() as Record<string, unknown>));
      }
    }
    return result;
  }

  isLegacySuperAdmin(data: Record<string, unknown>): boolean {
    return data.role === UserRole.ADMIN && !Array.isArray(data.roleIds);
  }

  async resolve(data: Record<string, unknown>): Promise<ResolvedAccess> {
    const role = (data.role as UserRole) ?? UserRole.SHOP_OWNER;
    const roleIds = Array.isArray(data.roleIds)
      ? (data.roleIds as unknown[]).filter((id): id is string => typeof id === 'string')
      : null;

    if (role === UserRole.ADMIN) {
      const isSuperAdmin = roleIds === null || roleIds.includes(SUPER_ADMIN_ROLE_ID);
      if (isSuperAdmin) {
        return this.build(AccessScope.PLATFORM, allPermissionsFor(AccessScope.PLATFORM), [
          { id: SUPER_ADMIN_ROLE_ID, name: SUPER_ADMIN_ROLE_NAME },
        ], true);
      }
      return this.fromRoles(AccessScope.PLATFORM, roleIds, null);
    }

    if (role === UserRole.SHOP_OWNER) {
      return this.build(AccessScope.SHOP, allPermissionsFor(AccessScope.SHOP), [
        { id: SHOP_OWNER_ROLE_ID, name: SHOP_OWNER_ROLE_NAME },
      ], false);
    }

    if (roleIds === null) {
      const pages = Array.isArray(data.allowedPages)
        ? (data.allowedPages as unknown[]).map(String)
        : [];
      const label = typeof data.staffRole === 'string' && data.staffRole ? data.staffRole : 'Staff';
      return this.build(AccessScope.SHOP, permissionsFromLegacyPages(pages), [
        { id: 'legacy', name: label },
      ], false);
    }

    return this.fromRoles(AccessScope.SHOP, roleIds, (data.shopId as string | null) ?? null);
  }

  private async fromRoles(
    scope: AccessScope,
    roleIds: readonly string[],
    shopId: string | null,
  ): Promise<ResolvedAccess> {
    const loaded = await this.loadRoles(roleIds);
    const granted: string[] = [];
    const summaries: AssignedRoleSummary[] = [];
    for (const id of roleIds) {
      const record = loaded.get(id);
      if (!record || !record.isActive || record.scope !== scope) continue;
      if (scope === AccessScope.SHOP && record.shopId !== shopId) continue;
      granted.push(...record.permissions);
      summaries.push({ id: record.id, name: record.name });
    }
    return this.build(scope, normalizePermissions(scope, granted), summaries, false);
  }

  private build(
    scope: AccessScope,
    permissions: string[],
    roles: AssignedRoleSummary[],
    isSuperAdmin: boolean,
  ): ResolvedAccess {
    return {
      scope,
      permissions,
      roles,
      isSuperAdmin,
      allowedPages: scope === AccessScope.SHOP ? pagesFromPermissions(permissions) : undefined,
    };
  }
}
