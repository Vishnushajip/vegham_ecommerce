import { createHash, randomBytes } from 'crypto';
import { HttpStatus, Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import {
  AccountStatus,
  COLLECTIONS,
  UserRole,
  VIEW_SESSION_TTL_MINUTES,
} from '../../common/constants/domain.constants';
import {
  AccessScope,
  allPermissionsFor,
  pagesFromPermissions,
} from '../../common/constants/permissions';
import { AppException } from '../../common/utils/helpers';
import { AuthUser } from '../../common/types/api.types';
import { AuditService } from '../audit/audit.service';

export interface ViewSessionGrant {
  token: string;
  shopId: string;
  shopName: string;
  expiresAt: string;
}

export const VIEW_SESSION_ROLE = { id: 'admin_view_session', name: 'Admin view' };

export function hashViewSessionToken(token: string): string {
  return createHash('sha256').update(token, 'utf8').digest('hex');
}

function invalidSession(message = 'This shop view session is not valid. Open the shop again.'): AppException {
  return new AppException('VIEW_SESSION_INVALID', message, HttpStatus.FORBIDDEN);
}

function expiredSession(): AppException {
  return new AppException(
    'VIEW_SESSION_EXPIRED',
    'The shop view session has ended. Open the shop again to continue.',
    HttpStatus.FORBIDDEN,
  );
}

export function canOpenShopAccounts(user: AuthUser): boolean {
  return (
    user.role === UserRole.ADMIN &&
    (user.isSuperAdmin === true || (user.permissions ?? []).includes('shops.manage'))
  );
}

@Injectable()
export class ViewSessionsService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly audit: AuditService,
  ) {}

  private get sessions() {
    return this.firebase.firestore.collection(COLLECTIONS.SHOP_VIEW_SESSIONS);
  }

  async start(admin: AuthUser, shopId: string): Promise<ViewSessionGrant> {
    if (!canOpenShopAccounts(admin)) {
      throw new AppException(
        'PERMISSION_DENIED',
        'You do not have permission to open shop accounts.',
        HttpStatus.FORBIDDEN,
      );
    }
    const shopDoc = await this.firebase.firestore.collection(COLLECTIONS.SHOPS).doc(shopId).get();
    if (!shopDoc.exists) {
      throw new AppException('SHOP_NOT_FOUND', 'Shop not found.', HttpStatus.NOT_FOUND);
    }
    const shop = shopDoc.data() as Record<string, unknown>;
    const ownerUid = (shop.ownerId as string) ?? '';
    if (!ownerUid) {
      throw new AppException(
        'SHOP_OWNER_MISSING',
        'This shop has no owner account to view.',
        HttpStatus.CONFLICT,
      );
    }

    const now = new Date();
    const active = await this.sessions
      .where('adminUid', '==', admin.uid)
      .where('endedAt', '==', null)
      .get();
    if (!active.empty) {
      const batch = this.firebase.firestore.batch();
      for (const doc of active.docs) {
        batch.update(doc.ref, { endedAt: now.toISOString(), endReason: 'REPLACED' });
      }
      await batch.commit();
    }

    const token = randomBytes(32).toString('base64url');
    const expiresAt = new Date(now.getTime() + VIEW_SESSION_TTL_MINUTES * 60_000).toISOString();
    const shopName = (shop.shopName as string) ?? '';
    await this.sessions.doc(hashViewSessionToken(token)).set({
      adminUid: admin.uid,
      adminName: admin.name,
      shopId,
      shopName,
      ownerUid,
      createdAt: now.toISOString(),
      expiresAt,
      endedAt: null,
      endReason: null,
    });

    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      actorName: admin.name,
      action: 'SHOP_VIEW_SESSION_STARTED',
      targetType: 'SHOP',
      targetId: shopId,
      targetName: shopName,
      shopId,
      metadata: { expiresAt, durationMinutes: VIEW_SESSION_TTL_MINUTES },
    });

    return { token, shopId, shopName, expiresAt };
  }

  async end(admin: AuthUser, token: string | undefined): Promise<{ ended: boolean }> {
    const value = token?.trim();
    if (!value) return { ended: false };
    const ref = this.sessions.doc(hashViewSessionToken(value));
    const doc = await ref.get();
    if (!doc.exists) return { ended: false };
    const data = doc.data() as Record<string, unknown>;
    if (data.adminUid !== admin.uid) return { ended: false };
    if (data.endedAt) return { ended: true };

    await ref.update({ endedAt: new Date().toISOString(), endReason: 'EXITED' });
    await this.audit.record({
      actorId: admin.uid,
      actorRole: admin.role,
      actorName: admin.name,
      action: 'SHOP_VIEW_SESSION_ENDED',
      targetType: 'SHOP',
      targetId: (data.shopId as string) ?? '',
      targetName: (data.shopName as string) ?? '',
      shopId: (data.shopId as string) ?? null,
    });
    return { ended: true };
  }

  async endForShop(shopId: string, reason: string): Promise<void> {
    const active = await this.sessions
      .where('shopId', '==', shopId)
      .where('endedAt', '==', null)
      .get();
    if (active.empty) return;
    const batch = this.firebase.firestore.batch();
    const endedAt = new Date().toISOString();
    for (const doc of active.docs) {
      batch.update(doc.ref, { endedAt, endReason: reason });
    }
    await batch.commit();
  }

  async impersonate(admin: AuthUser, token: string): Promise<AuthUser> {
    if (!canOpenShopAccounts(admin)) {
      throw invalidSession('You no longer have permission to open shop accounts.');
    }
    const value = token.trim();
    if (!value || value.length > 128) throw invalidSession();

    const doc = await this.sessions.doc(hashViewSessionToken(value)).get();
    if (!doc.exists) throw invalidSession();
    const session = doc.data() as Record<string, unknown>;
    if (session.adminUid !== admin.uid) throw invalidSession();
    if (session.endedAt) throw expiredSession();
    const expiresAt = (session.expiresAt as string) ?? '';
    if (!(Date.parse(expiresAt) > Date.now())) throw expiredSession();

    const shopId = (session.shopId as string) ?? '';
    const ownerUid = (session.ownerUid as string) ?? '';
    const [shopDoc, ownerDoc] = await Promise.all([
      this.firebase.firestore.collection(COLLECTIONS.SHOPS).doc(shopId).get(),
      this.firebase.firestore.collection(COLLECTIONS.USERS).doc(ownerUid).get(),
    ]);
    if (!shopDoc.exists) throw invalidSession('This shop no longer exists.');
    const shop = shopDoc.data() as Record<string, unknown>;
    const owner = (ownerDoc.data() ?? {}) as Record<string, unknown>;
    const permissions = allPermissionsFor(AccessScope.SHOP).filter((key) => key.endsWith('.view'));

    return {
      uid: ownerUid,
      email: (owner.email as string) ?? (shop.email as string) ?? '',
      name: (owner.name as string) ?? (shop.ownerName as string) ?? '',
      mobileNumber: (owner.mobileNumber as string) ?? (shop.mobileNumber as string) ?? '',
      role: UserRole.SHOP_OWNER,
      shopId,
      accountStatus: AccountStatus.ACTIVE,
      username: null,
      staffRole: null,
      scope: AccessScope.SHOP,
      permissions,
      allowedPages: pagesFromPermissions(permissions),
      roles: [VIEW_SESSION_ROLE],
      isSuperAdmin: false,
      mustChangePassword: false,
      viewSession: {
        shopId,
        shopName: (shop.shopName as string) ?? '',
        adminUid: admin.uid,
        adminName: admin.name,
        expiresAt,
      },
    };
  }
}
