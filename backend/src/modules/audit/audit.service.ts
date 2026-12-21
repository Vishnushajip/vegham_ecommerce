import { Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { COLLECTIONS } from '../../common/constants/domain.constants';

export interface AuditLogInput {
  actorId: string;
  actorRole: string;
  action: string;
  targetType: 'SHOP' | 'PRODUCT' | 'USER' | 'CATEGORY';
  targetId: string;
  metadata?: Record<string, unknown>;
}

@Injectable()
export class AuditService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  async record(input: AuditLogInput): Promise<void> {
    try {
      await this.firebase.firestore.collection(COLLECTIONS.AUDIT_LOGS).add({
        ...input,
        metadata: input.metadata ?? {},
        createdAt: new Date().toISOString(),
      });
    } catch {
      return;
    }
  }

  async listRecent(limit = 20) {
    const safeLimit = Math.max(1, Math.min(limit, 50));
    const snapshot = await this.firebase.firestore
      .collection(COLLECTIONS.AUDIT_LOGS)
      .orderBy('createdAt', 'desc')
      .limit(safeLimit)
      .get();
    return snapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
  }
}
