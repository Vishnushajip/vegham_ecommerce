import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { COLLECTIONS, UserRole } from '../../common/constants/domain.constants';
import {
  AccessScope,
  allPermissionsFor,
  isValidPermission,
  modulesFor,
  normalizePermissions,
  PLATFORM_PRESET_ROLES,
  SHOP_OWNER_ROLE_ID,
  SHOP_PRESET_ROLES,
  SUPER_ADMIN_ROLE_ID,
} from '../../common/constants/permissions';
import { AuthUser } from '../../common/types/api.types';
import { isSubset, permissionDenied } from '../../common/utils/access';
import { AppException } from '../../common/utils/helpers';
import { AuditService } from '../audit/audit.service';
import {
  AccessResolverService,
  SHOP_OWNER_ROLE_NAME,
  SUPER_ADMIN_ROLE_NAME,
} from './access-resolver.service';
import {
  CreateRoleDto,
  DeleteRoleDto,
  DuplicateRoleDto,
  RoleListQuery,
  UpdateRoleDto,
} from './dto/iam.dto';
import { auditBase, IamContext, presetRoleId } from './iam-context';
import { asStringArray, RoleRecord, RoleResponse, toRoleRecord } from './iam.records';

export interface ScopeMemberDoc {
  uid: string;
  data: Record<string, unknown>;
}

@Injectable()
export class RolesService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly audit: AuditService,
    private readonly access: AccessResolverService,
  ) {}

  private get roles() {
    return this.firebase.firestore.collection(COLLECTIONS.ROLES);
  }

  private get users() {
    return this.firebase.firestore.collection(COLLECTIONS.USERS);
  }

  catalog(context: IamContext) {
    const held = new Set(context.actor.permissions ?? []);
    return {
      scope: context.scope,
      modules: modulesFor(context.scope).map((module) => ({
        key: module.key,
        label: module.label,
        description: module.description,
        actions: module.actions.map((action) => {
          const key = `${module.key}.${action}`;
          return {
            action,
            key,
            label: module.actionLabels?.[action] ?? null,
            grantable: held.has(key),
          };
        }),
      })),
    };
  }

  systemRole(context: Pick<IamContext, 'scope' | 'shopId'>): RoleRecord {
    const isPlatform = context.scope === AccessScope.PLATFORM;
    return {
      id: isPlatform ? SUPER_ADMIN_ROLE_ID : SHOP_OWNER_ROLE_ID,
      scope: context.scope,
      shopId: context.shopId,
      name: isPlatform ? SUPER_ADMIN_ROLE_NAME : SHOP_OWNER_ROLE_NAME,
      description: isPlatform
        ? 'Full control of the platform, including other administrators. Cannot be changed.'
        : 'The shop\'s owner. Has every permission in the shop and cannot be changed.',
      permissions: allPermissionsFor(context.scope),
      isActive: true,
      isSystem: true,
      isPreset: false,
      createdBy: null,
      createdAt: '',
      updatedAt: '',
    };
  }

  async ensurePresets(context: Pick<IamContext, 'scope' | 'shopId'>): Promise<void> {
    const metaId =
      context.scope === AccessScope.PLATFORM ? 'platform' : `shop_${context.shopId}`;
    const metaRef = this.firebase.firestore.collection(COLLECTIONS.IAM_META).doc(metaId);
    if ((await metaRef.get()).exists) return;

    const presets =
      context.scope === AccessScope.PLATFORM ? PLATFORM_PRESET_ROLES : SHOP_PRESET_ROLES;
    const now = new Date().toISOString();
    for (const preset of presets) {
      const ref = this.roles.doc(presetRoleId(context, preset.key));
      if ((await ref.get()).exists) continue;
      await ref.set({
        scope: context.scope,
        shopId: context.shopId,
        name: preset.name,
        nameLower: preset.name.toLowerCase(),
        description: preset.description,
        permissions: normalizePermissions(context.scope, preset.permissions),
        isActive: true,
        isSystem: false,
        isPreset: true,
        createdBy: null,
        createdAt: now,
        updatedAt: now,
      });
    }
    await metaRef.set({ presetsSeededAt: now });
  }

  async loadScopeMembers(context: Pick<IamContext, 'scope' | 'shopId'>): Promise<ScopeMemberDoc[]> {
    const snap =
      context.scope === AccessScope.PLATFORM
        ? await this.users.where('role', '==', UserRole.ADMIN).get()
        : await this.users.where('shopId', '==', context.shopId).get();
    return snap.docs
      .map((doc) => ({ uid: doc.id, data: doc.data() as Record<string, unknown> }))
      .filter(({ data }) =>
        context.scope === AccessScope.PLATFORM
          ? data.role === UserRole.ADMIN
          : data.role === UserRole.SHOP_OWNER || data.role === UserRole.SHOP_STAFF,
      );
  }

  memberHoldsRole(member: ScopeMemberDoc, roleId: string): boolean {
    if (roleId === SUPER_ADMIN_ROLE_ID && this.access.isLegacySuperAdmin(member.data)) {
      return true;
    }
    if (roleId === SHOP_OWNER_ROLE_ID) return member.data.role === UserRole.SHOP_OWNER;
    return asStringArray(member.data.roleIds).includes(roleId);
  }

  async listScopeRoles(context: Pick<IamContext, 'scope' | 'shopId'>): Promise<RoleRecord[]> {
    await this.ensurePresets(context);
    const snap = await this.roles
      .where('scope', '==', context.scope)
      .where('shopId', '==', context.shopId)
      .get();
    const stored = snap.docs.map((doc) =>
      toRoleRecord(doc.id, doc.data() as Record<string, unknown>),
    );
    return [this.systemRole(context), ...stored];
  }

  async list(context: IamContext, query: RoleListQuery): Promise<RoleResponse[]> {
    const [roles, members] = await Promise.all([
      this.listScopeRoles(context),
      this.loadScopeMembers(context),
    ]);
    const search = query.search?.trim().toLowerCase() ?? '';
    const status = query.status ?? 'all';
    return roles
      .filter((role) =>
        status === 'all' ? true : status === 'active' ? role.isActive : !role.isActive,
      )
      .filter(
        (role) =>
          !search ||
          role.name.toLowerCase().includes(search) ||
          role.description.toLowerCase().includes(search),
      )
      .map((role) => ({
        ...role,
        memberCount: members.filter((m) => this.memberHoldsRole(m, role.id)).length,
      }))
      .sort((a, b) => {
        if (a.isSystem !== b.isSystem) return a.isSystem ? -1 : 1;
        return a.name.localeCompare(b.name);
      });
  }

  async getRole(context: Pick<IamContext, 'scope' | 'shopId'>, id: string): Promise<RoleRecord> {
    const system = this.systemRole(context);
    if (id === system.id) return system;
    const doc = await this.roles.doc(id).get();
    const role = doc.exists ? toRoleRecord(doc.id, doc.data() as Record<string, unknown>) : null;
    if (!role || role.scope !== context.scope || role.shopId !== context.shopId) {
      throw new AppException('ROLE_NOT_FOUND', 'Role not found.', HttpStatus.NOT_FOUND);
    }
    return role;
  }

  async get(context: IamContext, id: string): Promise<RoleResponse> {
    const [role, members] = await Promise.all([
      this.getRole(context, id),
      this.loadScopeMembers(context),
    ]);
    return {
      ...role,
      memberCount: members.filter((m) => this.memberHoldsRole(m, role.id)).length,
    };
  }

  assertGrantable(context: IamContext, permissions: readonly string[]): string[] {
    const invalid = permissions.filter((key) => !isValidPermission(context.scope, key));
    if (invalid.length > 0) {
      throw new AppException(
        'INVALID_PERMISSION',
        `Unknown permission: ${invalid.slice(0, 3).join(', ')}.`,
        HttpStatus.BAD_REQUEST,
      );
    }
    const normalized = normalizePermissions(context.scope, permissions);
    if (!isSubset(normalized, context.actor.permissions ?? [])) {
      throw permissionDenied('You cannot grant permissions you do not have yourself.');
    }
    return normalized;
  }

  assertRoleWithinActor(actor: AuthUser, role: RoleRecord): void {
    if (role.id === SUPER_ADMIN_ROLE_ID && !actor.isSuperAdmin) {
      throw permissionDenied('Only a Super Admin can manage the Super Admin role.');
    }
    if (!isSubset(role.permissions, actor.permissions ?? [])) {
      throw permissionDenied('This role has permissions beyond your own access.');
    }
  }

  private assertEditable(role: RoleRecord): void {
    if (role.isSystem) {
      throw new AppException(
        'ROLE_PROTECTED',
        `${role.name} is a protected system role and cannot be changed.`,
        HttpStatus.FORBIDDEN,
      );
    }
  }

  private async assertUniqueName(
    context: IamContext,
    name: string,
    exceptId?: string,
  ): Promise<void> {
    const lower = name.trim().toLowerCase();
    const roles = await this.listScopeRoles(context);
    if (roles.some((role) => role.id !== exceptId && role.name.toLowerCase() === lower)) {
      throw new AppException(
        'ROLE_NAME_TAKEN',
        'A role with this name already exists.',
        HttpStatus.CONFLICT,
      );
    }
  }

  async create(context: IamContext, dto: CreateRoleDto): Promise<RoleResponse> {
    const permissions = this.assertGrantable(context, dto.permissions);
    await this.assertUniqueName(context, dto.name);
    const now = new Date().toISOString();
    const data = {
      scope: context.scope,
      shopId: context.shopId,
      name: dto.name.trim(),
      nameLower: dto.name.trim().toLowerCase(),
      description: dto.description?.trim() ?? '',
      permissions,
      isActive: dto.isActive ?? true,
      isSystem: false,
      isPreset: false,
      createdBy: context.actor.uid,
      createdAt: now,
      updatedAt: now,
    };
    const ref = await this.roles.add(data);
    await this.audit.record({
      ...auditBase(context),
      action: 'ROLE_CREATED',
      targetType: 'ROLE',
      targetId: ref.id,
      targetName: data.name,
      metadata: { permissions },
    });
    return { ...toRoleRecord(ref.id, data), memberCount: 0 };
  }

  async update(context: IamContext, id: string, dto: UpdateRoleDto): Promise<RoleResponse> {
    const role = await this.getRole(context, id);
    this.assertEditable(role);
    this.assertRoleWithinActor(context.actor, role);

    const updates: Record<string, unknown> = { updatedAt: new Date().toISOString() };
    const metadata: Record<string, unknown> = {};
    if (dto.name !== undefined && dto.name.trim() !== role.name) {
      await this.assertUniqueName(context, dto.name, id);
      updates.name = dto.name.trim();
      updates.nameLower = dto.name.trim().toLowerCase();
      metadata.renamedFrom = role.name;
    }
    if (dto.description !== undefined) updates.description = dto.description.trim();
    if (dto.permissions !== undefined) {
      const next = this.assertGrantable(context, dto.permissions);
      updates.permissions = next;
      metadata.added = next.filter((key) => !role.permissions.includes(key));
      metadata.removed = role.permissions.filter((key) => !next.includes(key));
    }
    if (dto.isActive !== undefined && dto.isActive !== role.isActive) {
      updates.isActive = dto.isActive;
      metadata.isActive = dto.isActive;
    }

    await this.roles.doc(id).update(updates);
    const action =
      metadata.isActive === undefined
        ? 'ROLE_UPDATED'
        : metadata.isActive
          ? 'ROLE_ACTIVATED'
          : 'ROLE_DEACTIVATED';
    await this.audit.record({
      ...auditBase(context),
      action,
      targetType: 'ROLE',
      targetId: id,
      targetName: (updates.name as string) ?? role.name,
      metadata,
    });
    return this.get(context, id);
  }

  async duplicate(context: IamContext, id: string, dto: DuplicateRoleDto): Promise<RoleResponse> {
    const source = await this.getRole(context, id);
    const existing = new Set((await this.listScopeRoles(context)).map((r) => r.name.toLowerCase()));
    let name = dto.name?.trim() || `${source.name} copy`.slice(0, 40);
    if (!dto.name) {
      let counter = 2;
      while (existing.has(name.toLowerCase())) {
        name = `${source.name} copy ${counter++}`.slice(0, 40);
      }
    }
    return this.create(context, {
      name,
      description: source.description,
      permissions: source.permissions,
      isActive: true,
    });
  }

  async remove(
    context: IamContext,
    id: string,
    dto: DeleteRoleDto,
  ): Promise<{ deleted: boolean; affectedMembers: number }> {
    const role = await this.getRole(context, id);
    this.assertEditable(role);
    this.assertRoleWithinActor(context.actor, role);

    const holders = (await this.loadScopeMembers(context)).filter((m) =>
      this.memberHoldsRole(m, id),
    );
    if (holders.some((m) => m.uid === context.actor.uid)) {
      throw new AppException(
        'ROLE_ASSIGNED_TO_SELF',
        'You cannot delete a role that is assigned to you.',
        HttpStatus.CONFLICT,
      );
    }

    let replacement: string | null = null;
    if (holders.length > 0) {
      if (dto.reassignToRoleId) {
        if (dto.reassignToRoleId === id) {
          throw new AppException(
            'INVALID_REASSIGNMENT',
            'Choose a different role to move members to.',
            HttpStatus.BAD_REQUEST,
          );
        }
        const target = await this.getRole(context, dto.reassignToRoleId);
        if (target.id === SHOP_OWNER_ROLE_ID || !target.isActive) {
          throw new AppException(
            'INVALID_REASSIGNMENT',
            'Members can only be moved to an active, assignable role.',
            HttpStatus.BAD_REQUEST,
          );
        }
        this.assertRoleWithinActor(context.actor, target);
        replacement = target.id;
      } else if (!dto.removeFromMembers) {
        throw new AppException(
          'ROLE_IN_USE',
          `This role is assigned to ${holders.length} member(s). Move them to another role or confirm they will lose this access.`,
          HttpStatus.CONFLICT,
        );
      }
    }

    const now = new Date().toISOString();
    const batch = this.firebase.firestore.batch();
    for (const holder of holders) {
      const current = asStringArray(holder.data.roleIds).filter((rid) => rid !== id);
      const next =
        replacement === SUPER_ADMIN_ROLE_ID
          ? [SUPER_ADMIN_ROLE_ID]
          : replacement && !current.includes(replacement)
            ? [...current, replacement]
            : current;
      batch.update(this.users.doc(holder.uid), { roleIds: next, updatedAt: now });
    }
    batch.delete(this.roles.doc(id));
    await batch.commit();

    await this.audit.record({
      ...auditBase(context),
      action: 'ROLE_DELETED',
      targetType: 'ROLE',
      targetId: id,
      targetName: role.name,
      metadata: {
        affectedMembers: holders.length,
        reassignedTo: replacement,
      },
    });
    return { deleted: true, affectedMembers: holders.length };
  }
}
