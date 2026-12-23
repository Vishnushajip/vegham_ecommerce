import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  AccountStatus,
  COLLECTIONS,
  UserRole,
} from '../../common/constants/domain.constants';
import {
  AccessScope,
  SHOP_OWNER_ROLE_ID,
  SUPER_ADMIN_ROLE_ID,
} from '../../common/constants/permissions';
import {
  generateTemporaryPassword,
  generateUsername,
  loginEmailFor,
} from '../../common/security/credentials';
import { PaginatedResult } from '../../common/types/api.types';
import { isSubset, permissionDenied } from '../../common/utils/access';
import {
  AppException,
  clampPageLimit,
  decodeCursor,
  encodeCursor,
} from '../../common/utils/helpers';
import { AuditService } from '../audit/audit.service';
import { AccessResolverService } from './access-resolver.service';
import { CreateMemberDto, MemberListQuery, UpdateMemberDto } from './dto/iam.dto';
import { auditBase, IamContext, memberAccountType } from './iam-context';
import { asString, asStringArray, MemberResponse, RoleRecord } from './iam.records';
import { RolesService, ScopeMemberDoc } from './roles.service';

export interface IssuedCredentials {
  username: string;
  loginEmail: string;
  temporaryPassword: string;
}

const MAX_USERNAME_ATTEMPTS = 5;

@Injectable()
export class MembersService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly audit: AuditService,
    private readonly access: AccessResolverService,
    private readonly roles: RolesService,
  ) {}

  private get users() {
    return this.firebase.firestore.collection(COLLECTIONS.USERS);
  }

  private toResponse(
    member: ScopeMemberDoc,
    scope: AccessScope,
    roleIndex: Map<string, RoleRecord>,
  ): MemberResponse {
    const { uid, data } = member;
    const isOwner = data.role === UserRole.SHOP_OWNER;
    const isSuperAdmin =
      this.access.isLegacySuperAdmin(data) ||
      asStringArray(data.roleIds).includes(SUPER_ADMIN_ROLE_ID);
    const roleIds = isOwner
      ? [SHOP_OWNER_ROLE_ID]
      : isSuperAdmin
        ? [SUPER_ADMIN_ROLE_ID]
        : asStringArray(data.roleIds);
    const legacyTitle = asString(data.staffRole);
    return {
      uid,
      name: asString(data.name),
      email: asString(data.contactEmail, data.loginEmail ? '' : asString(data.email)),
      username: asString(data.username),
      loginEmail: asString(data.loginEmail, asString(data.email)),
      mobileNumber: asString(data.mobileNumber),
      jobTitle: asString(data.jobTitle, legacyTitle),
      accountType: (data.role as UserRole) ?? memberAccountType(scope),
      scope,
      shopId: (data.shopId as string | null) ?? null,
      roleIds,
      roles: roleIds
        .map((id) => roleIndex.get(id))
        .filter((role): role is RoleRecord => role !== undefined)
        .map((role) => ({ id: role.id, name: role.name, isActive: role.isActive })),
      isSuperAdmin,
      accountStatus: (data.accountStatus as AccountStatus) ?? AccountStatus.ACTIVE,
      mustChangePassword: data.mustChangePassword === true,
      lastLoginAt: (data.lastLoginAt as string | null) ?? null,
      createdAt: asString(data.createdAt),
      updatedAt: asString(data.updatedAt),
    };
  }

  private async roleIndex(context: IamContext): Promise<Map<string, RoleRecord>> {
    const roles = await this.roles.listScopeRoles(context);
    return new Map(roles.map((role) => [role.id, role]));
  }

  async list(
    context: IamContext,
    query: MemberListQuery,
  ): Promise<PaginatedResult<MemberResponse>> {
    const [members, index] = await Promise.all([
      this.roles.loadScopeMembers(context),
      this.roleIndex(context),
    ]);
    const search = query.search?.trim().toLowerCase() ?? '';
    const filtered = members
      .map((member) => this.toResponse(member, context.scope, index))
      .filter((m) => !query.status || m.accountStatus === query.status)
      .filter((m) => !query.roleId || m.roleIds.includes(query.roleId))
      .filter(
        (m) =>
          !search ||
          [m.name, m.username, m.email, m.mobileNumber, m.jobTitle].some((value) =>
            value.toLowerCase().includes(search),
          ),
      )
      .sort((a, b) =>
        a.createdAt === b.createdAt
          ? b.uid.localeCompare(a.uid)
          : b.createdAt.localeCompare(a.createdAt),
      );

    const limit = clampPageLimit(query.limit, 20, 50);
    const cursor = decodeCursor(query.cursor);
    const start = cursor
      ? filtered.findIndex(
          (m) =>
            m.createdAt < cursor.createdAt ||
            (m.createdAt === cursor.createdAt && m.uid < cursor.id),
        )
      : 0;
    const page = start < 0 ? [] : filtered.slice(start, start + limit);
    const hasMore = start >= 0 && start + limit < filtered.length;
    const last = page[page.length - 1];
    return {
      items: page,
      hasMore,
      nextCursor: hasMore && last ? encodeCursor(last.createdAt, last.uid) : null,
    };
  }

  async get(context: IamContext, uid: string): Promise<MemberResponse> {
    const member = await this.loadMember(context, uid);
    return this.toResponse(member, context.scope, await this.roleIndex(context));
  }

  private async loadMember(context: IamContext, uid: string): Promise<ScopeMemberDoc> {
    const doc = await this.users.doc(uid).get();
    const data = doc.exists ? (doc.data() as Record<string, unknown>) : null;
    const inScope =
      data !== null &&
      (context.scope === AccessScope.PLATFORM
        ? data.role === UserRole.ADMIN
        : (data.role === UserRole.SHOP_STAFF || data.role === UserRole.SHOP_OWNER) &&
          data.shopId === context.shopId);
    if (!data || !inScope) {
      throw new AppException('MEMBER_NOT_FOUND', 'Team member not found.', HttpStatus.NOT_FOUND);
    }
    return { uid, data };
  }

  private async loadManageableMember(
    context: IamContext,
    uid: string,
  ): Promise<ScopeMemberDoc> {
    const member = await this.loadMember(context, uid);
    if (uid === context.actor.uid) {
      throw permissionDenied(
        'You cannot change your own access. Use Settings to update your profile or password.',
      );
    }
    if (member.data.role === UserRole.SHOP_OWNER) {
      throw permissionDenied('The shop owner\'s account cannot be managed here.');
    }
    const resolved = await this.access.resolve(member.data);
    if (resolved.isSuperAdmin && !context.actor.isSuperAdmin) {
      throw permissionDenied('Only a Super Admin can manage another Super Admin.');
    }
    if (!isSubset(resolved.permissions, context.actor.permissions ?? [])) {
      throw permissionDenied('This member has access beyond your own and cannot be managed by you.');
    }
    return member;
  }

  private async assertAnotherSuperAdmin(context: IamContext, uid: string): Promise<void> {
    const members = await this.roles.loadScopeMembers(context);
    const others = members.filter(
      (m) =>
        m.uid !== uid &&
        (m.data.accountStatus ?? AccountStatus.ACTIVE) === AccountStatus.ACTIVE &&
        this.roles.memberHoldsRole(m, SUPER_ADMIN_ROLE_ID),
    );
    if (others.length === 0) {
      throw new AppException(
        'LAST_SUPER_ADMIN',
        'At least one active Super Admin must remain.',
        HttpStatus.CONFLICT,
      );
    }
  }

  private async resolveAssignableRoles(
    context: IamContext,
    requested: readonly string[],
  ): Promise<string[]> {
    const unique = [...new Set(requested)];
    if (unique.includes(SHOP_OWNER_ROLE_ID)) {
      throw permissionDenied('The Shop Owner role cannot be assigned.');
    }
    if (unique.includes(SUPER_ADMIN_ROLE_ID)) {
      if (context.scope !== AccessScope.PLATFORM || !context.actor.isSuperAdmin) {
        throw permissionDenied('Only a Super Admin can assign the Super Admin role.');
      }
      return [SUPER_ADMIN_ROLE_ID];
    }
    for (const id of unique) {
      const role = await this.roles.getRole(context, id);
      if (!role.isActive) {
        throw new AppException(
          'ROLE_INACTIVE',
          `${role.name} is inactive and cannot be assigned.`,
          HttpStatus.BAD_REQUEST,
        );
      }
      this.roles.assertRoleWithinActor(context.actor, role);
    }
    return unique;
  }

  private async createAuthAccount(
    username: string,
    generated: boolean,
    name: string,
    password: string,
  ): Promise<{ uid: string; username: string }> {
    let candidate = username;
    for (let attempt = 0; attempt < MAX_USERNAME_ATTEMPTS; attempt++) {
      try {
        const created = await this.firebase.auth.createUser({
          email: loginEmailFor(candidate),
          password,
          displayName: name,
          disabled: false,
        });
        return { uid: created.uid, username: candidate };
      } catch (err) {
        if ((err as { code?: string }).code !== 'auth/email-already-exists') {
          throw new AppException(
            'ACCOUNT_PROVISION_FAILED',
            'Could not create the sign-in account. Please try again.',
            HttpStatus.BAD_GATEWAY,
          );
        }
        if (!generated) {
          throw new AppException(
            'USERNAME_TAKEN',
            'This username is already taken. Choose another one.',
            HttpStatus.CONFLICT,
          );
        }
        candidate = generateUsername(name);
      }
    }
    throw new AppException(
      'USERNAME_TAKEN',
      'Could not find a free username. Enter one manually.',
      HttpStatus.CONFLICT,
    );
  }

  async create(
    context: IamContext,
    dto: CreateMemberDto,
  ): Promise<{ member: MemberResponse; credentials: IssuedCredentials }> {
    const roleIds = await this.resolveAssignableRoles(context, dto.roleIds);
    const name = dto.name.trim();
    const temporaryPassword = generateTemporaryPassword();
    const account = await this.createAuthAccount(
      dto.username ?? generateUsername(name),
      dto.username === undefined,
      name,
      temporaryPassword,
    );
    const accountType = memberAccountType(context.scope);
    const now = new Date().toISOString();
    const loginEmail = loginEmailFor(account.username);
    const profile: Record<string, unknown> = {
      id: account.uid,
      name,
      email: dto.email ?? '',
      contactEmail: dto.email ?? '',
      loginEmail,
      username: account.username,
      mobileNumber: dto.mobileNumber ?? '',
      jobTitle: dto.jobTitle ?? '',
      role: accountType,
      roleIds,
      shopId: context.shopId,
      accountStatus: AccountStatus.ACTIVE,
      mustChangePassword: true,
      lastLoginAt: null,
      createdBy: context.actor.uid,
      createdAt: now,
      updatedAt: now,
    };

    try {
      await this.firebase.auth.setCustomUserClaims(account.uid, {
        role: accountType,
        shopId: context.shopId,
      });
      await this.users.doc(account.uid).set(profile);
    } catch {
      await this.firebase.auth.deleteUser(account.uid).catch(() => undefined);
      await this.users.doc(account.uid).delete().catch(() => undefined);
      throw new AppException(
        'ACCOUNT_PROVISION_FAILED',
        'Could not save the team member. No account was created.',
        HttpStatus.INTERNAL_SERVER_ERROR,
      );
    }

    await this.audit.record({
      ...auditBase(context),
      action: 'MEMBER_CREATED',
      targetType: 'USER',
      targetId: account.uid,
      targetName: name,
      metadata: { username: account.username, roleIds },
    });

    return {
      member: this.toResponse(
        { uid: account.uid, data: profile },
        context.scope,
        await this.roleIndex(context),
      ),
      credentials: { username: account.username, loginEmail, temporaryPassword },
    };
  }

  async update(context: IamContext, uid: string, dto: UpdateMemberDto): Promise<MemberResponse> {
    const member = await this.loadManageableMember(context, uid);
    const current = member.data;
    const updates: Record<string, unknown> = {};
    const authUpdates: { email?: string; displayName?: string; disabled?: boolean } = {};
    const actions: { action: string; metadata: Record<string, unknown> }[] = [];
    const wasSuperAdmin = (await this.access.resolve(current)).isSuperAdmin;
    const editsDetails = [dto.name, dto.email, dto.mobileNumber, dto.jobTitle, dto.username, dto.roleIds].some(
      (value) => value !== undefined,
    );
    if (editsDetails && !context.actor.permissions?.includes(this.editPermission(context))) {
      throw permissionDenied('You cannot edit team members.');
    }

    if (dto.name !== undefined && dto.name !== current.name) {
      updates.name = dto.name;
      authUpdates.displayName = dto.name;
    }
    if (dto.email !== undefined) {
      updates.contactEmail = dto.email;
      updates.email = dto.email;
    }
    if (dto.mobileNumber !== undefined) updates.mobileNumber = dto.mobileNumber;
    if (dto.jobTitle !== undefined) updates.jobTitle = dto.jobTitle;

    if (dto.username !== undefined && dto.username !== current.username) {
      if (!context.actor.permissions?.includes(this.managePermission(context))) {
        throw permissionDenied('Changing usernames requires permission to manage credentials.');
      }
      authUpdates.email = loginEmailFor(dto.username);
      updates.username = dto.username;
      updates.loginEmail = authUpdates.email;
      actions.push({
        action: 'MEMBER_USERNAME_CHANGED',
        metadata: { from: current.username ?? null, to: dto.username },
      });
    }

    if (dto.roleIds !== undefined) {
      const next = await this.resolveAssignableRoles(context, dto.roleIds);
      if (wasSuperAdmin && !next.includes(SUPER_ADMIN_ROLE_ID)) {
        await this.assertAnotherSuperAdmin(context, uid);
      }
      const previous = asStringArray(current.roleIds);
      updates.roleIds = next;
      if (current.role === UserRole.SHOP_STAFF && !Array.isArray(current.roleIds)) {
        updates.allowedPages = [];
      }
      actions.push({
        action: 'MEMBER_ROLES_CHANGED',
        metadata: {
          assigned: next.filter((id) => !previous.includes(id)),
          unassigned: previous.filter((id) => !next.includes(id)),
        },
      });
    }

    if (dto.accountStatus !== undefined && dto.accountStatus !== current.accountStatus) {
      const activating = dto.accountStatus === AccountStatus.ACTIVE;
      const needed = this.statusPermission(context, activating);
      if (!context.actor.permissions?.includes(needed)) {
        throw permissionDenied(
          activating ? 'You cannot activate accounts.' : 'You cannot deactivate accounts.',
        );
      }
      if (!activating && wasSuperAdmin) await this.assertAnotherSuperAdmin(context, uid);
      updates.accountStatus = dto.accountStatus;
      authUpdates.disabled = !activating;
      actions.push({
        action: activating ? 'MEMBER_ACTIVATED' : 'MEMBER_DEACTIVATED',
        metadata: {},
      });
    }

    if (Object.keys(authUpdates).length > 0) {
      try {
        await this.firebase.auth.updateUser(uid, authUpdates);
      } catch (err) {
        if ((err as { code?: string }).code === 'auth/email-already-exists') {
          throw new AppException(
            'USERNAME_TAKEN',
            'This username is already taken. Choose another one.',
            HttpStatus.CONFLICT,
          );
        }
        throw new AppException(
          'MEMBER_UPDATE_FAILED',
          'Could not update the sign-in account.',
          HttpStatus.BAD_GATEWAY,
        );
      }
    }
    if (authUpdates.email !== undefined || authUpdates.disabled === true) {
      await this.firebase.auth.revokeRefreshTokens(uid);
    }

    if (Object.keys(updates).length > 0) {
      updates.updatedAt = new Date().toISOString();
      await this.users.doc(uid).update(updates);
    }

    const profileFields = ['name', 'email', 'mobileNumber', 'jobTitle'].filter(
      (key) => key in updates,
    );
    if (profileFields.length > 0) {
      actions.push({ action: 'MEMBER_UPDATED', metadata: { changed: profileFields } });
    }
    for (const entry of actions) {
      await this.audit.record({
        ...auditBase(context),
        action: entry.action,
        targetType: 'USER',
        targetId: uid,
        targetName: (updates.name as string) ?? asString(current.name),
        metadata: entry.metadata,
      });
    }
    return this.get(context, uid);
  }

  private editPermission(context: IamContext): string {
    return context.scope === AccessScope.PLATFORM ? 'users.edit' : 'employees.edit';
  }

  private managePermission(context: IamContext): string {
    return context.scope === AccessScope.PLATFORM ? 'users.manage' : 'employees.manage';
  }

  private statusPermission(context: IamContext, activating: boolean): string {
    const module = context.scope === AccessScope.PLATFORM ? 'users' : 'employees';
    return `${module}.${activating ? 'activate' : 'deactivate'}`;
  }

  async resetPassword(context: IamContext, uid: string): Promise<IssuedCredentials> {
    const member = await this.loadManageableMember(context, uid);
    const temporaryPassword = generateTemporaryPassword();
    await this.firebase.auth.updateUser(uid, { password: temporaryPassword });
    await this.firebase.auth.revokeRefreshTokens(uid);
    await this.users.doc(uid).update({
      mustChangePassword: true,
      passwordResetAt: new Date().toISOString(),
      updatedAt: new Date().toISOString(),
    });
    await this.audit.record({
      ...auditBase(context),
      action: 'MEMBER_PASSWORD_RESET',
      targetType: 'USER',
      targetId: uid,
      targetName: asString(member.data.name),
    });
    const username = asString(member.data.username);
    return {
      username,
      loginEmail: asString(member.data.loginEmail, asString(member.data.email)),
      temporaryPassword,
    };
  }

  async revokeSessions(context: IamContext, uid: string): Promise<{ revoked: boolean }> {
    const member = await this.loadManageableMember(context, uid);
    await this.firebase.auth.revokeRefreshTokens(uid);
    await this.users.doc(uid).update({ sessionsRevokedAt: new Date().toISOString() });
    await this.audit.record({
      ...auditBase(context),
      action: 'MEMBER_SESSIONS_REVOKED',
      targetType: 'USER',
      targetId: uid,
      targetName: asString(member.data.name),
    });
    return { revoked: true };
  }

  async remove(context: IamContext, uid: string): Promise<{ deleted: boolean }> {
    const member = await this.loadManageableMember(context, uid);
    if ((await this.access.resolve(member.data)).isSuperAdmin) {
      await this.assertAnotherSuperAdmin(context, uid);
    }
    try {
      await this.firebase.auth.deleteUser(uid);
    } catch (err) {
      if ((err as { code?: string }).code !== 'auth/user-not-found') {
        throw new AppException(
          'MEMBER_DELETE_FAILED',
          'Could not remove the sign-in account. Nothing was deleted.',
          HttpStatus.BAD_GATEWAY,
        );
      }
    }
    await this.users.doc(uid).delete();
    await this.audit.record({
      ...auditBase(context),
      action: 'MEMBER_DELETED',
      targetType: 'USER',
      targetId: uid,
      targetName: asString(member.data.name),
      metadata: { username: member.data.username ?? null },
    });
    return { deleted: true };
  }
}
