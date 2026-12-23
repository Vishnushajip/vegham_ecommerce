import { Injectable } from '@nestjs/common';
import { FieldPath } from 'firebase-admin/firestore';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { COLLECTIONS } from '../../common/constants/domain.constants';
import { clampPageLimit, decodeCursor, encodeCursor } from '../../common/utils/helpers';
import { PaginatedResult } from '../../common/types/api.types';

export interface AuditLogInput {
  actorId: string;
  actorRole: string;
  action: string;
  targetType: 'SHOP' | 'PRODUCT' | 'USER' | 'CATEGORY' | 'ROLE' | 'SETTINGS';
  targetId: string;
  metadata?: Record<string, unknown>;
  actorName?: string;
  targetName?: string;
  shopId?: string | null;
}

export interface AuditLogEntry {
  id: string;
  actorId: string;
  actorName: string;
  actorRole: string;
  action: string;
  targetType: string;
  targetId: string;
  targetName: string;
  shopId: string | null;
  metadata: Record<string, unknown>;
  createdAt: string;
}

const SENSITIVE_KEYS = /password|token|secret|credential/i;

function scrub(metadata: Record<string, unknown>): Record<string, unknown> {
  return Object.fromEntries(
    Object.entries(metadata).filter(([key]) => !SENSITIVE_KEYS.test(key) || key === 'passwordChanged'),
  );
}

@Injectable()
export class AuditService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  private get logs() {
    return this.firebase.firestore.collection(COLLECTIONS.AUDIT_LOGS);
  }

  async record(input: AuditLogInput): Promise<void> {
    try {
      await this.logs.add({
        actorId: input.actorId,
        actorRole: input.actorRole,
        actorName: input.actorName ?? '',
        action: input.action,
        targetType: input.targetType,
        targetId: input.targetId,
        targetName: input.targetName ?? '',
        shopId: input.shopId ?? null,
        metadata: scrub(input.metadata ?? {}),
        createdAt: new Date().toISOString(),
      });
    } catch {
      return;
    }
  }

  async list(query: {
    shopId?: string | null;
    cursor?: string;
    limit?: number;
  }): Promise<PaginatedResult<AuditLogEntry>> {
    const limit = clampPageLimit(query.limit, 20, 50);
    let ref: FirebaseFirestore.Query = this.logs;
    if (query.shopId !== undefined) {
      ref = ref.where('shopId', '==', query.shopId);
    }
    ref = ref.orderBy('createdAt', 'desc').orderBy(FieldPath.documentId(), 'desc');
    const cursor = decodeCursor(query.cursor);
    if (cursor) ref = ref.startAfter(cursor.createdAt, cursor.id);

    const snap = await ref.limit(limit + 1).get();
    const docs = snap.docs.slice(0, limit);
    const items = docs.map((doc) => {
      const data = doc.data() as Record<string, unknown>;
      return {
        id: doc.id,
        actorId: String(data.actorId ?? ''),
        actorName: String(data.actorName ?? ''),
        actorRole: String(data.actorRole ?? ''),
        action: String(data.action ?? ''),
        targetType: String(data.targetType ?? ''),
        targetId: String(data.targetId ?? ''),
        targetName: String(data.targetName ?? ''),
        shopId: (data.shopId as string | null) ?? null,
        metadata: scrub((data.metadata as Record<string, unknown>) ?? {}),
        createdAt: String(data.createdAt ?? ''),
      };
    });
    const hasMore = snap.docs.length > limit;
    const last = items[items.length - 1];
    return {
      items,
      hasMore,
      nextCursor: hasMore && last ? encodeCursor(last.createdAt, last.id) : null,
    };
  }
}
