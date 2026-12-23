import { Injectable } from '@nestjs/common';
import { FirebaseAdminService } from '../../infrastructure/firebase/firebase-admin.service';
import { COLLECTIONS } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';
import { AuditService } from '../audit/audit.service';
import { UpdatePlatformSettingsDto } from './platform-settings.dto';

export interface PlatformSettings {
  platformName: string;
  supportEmail: string;
  supportPhone: string;
  businessAddress: string;
  updatedAt: string | null;
  updatedBy: string | null;
}

const DEFAULTS: PlatformSettings = {
  platformName: 'Vegham Delivery',
  supportEmail: '',
  supportPhone: '',
  businessAddress: '',
  updatedAt: null,
  updatedBy: null,
};

@Injectable()
export class PlatformSettingsService {
  constructor(
    private readonly firebase: FirebaseAdminService,
    private readonly audit: AuditService,
  ) {}

  private get ref() {
    return this.firebase.firestore.collection(COLLECTIONS.PLATFORM_SETTINGS).doc('general');
  }

  async get(): Promise<PlatformSettings> {
    const doc = await this.ref.get();
    return { ...DEFAULTS, ...((doc.data() ?? {}) as Partial<PlatformSettings>) };
  }

  async support() {
    const { platformName, supportEmail, supportPhone } = await this.get();
    return { platformName, supportEmail, supportPhone };
  }

  async update(user: AuthUser, dto: UpdatePlatformSettingsDto): Promise<PlatformSettings> {
    const current = await this.get();
    const changes = Object.fromEntries(
      Object.entries(dto).filter(
        ([key, value]) => value !== undefined && current[key as keyof PlatformSettings] !== value,
      ),
    );
    if (Object.keys(changes).length === 0) return current;
    const next = {
      ...current,
      ...changes,
      updatedAt: new Date().toISOString(),
      updatedBy: user.uid,
    };
    await this.ref.set(next);
    await this.audit.record({
      actorId: user.uid,
      actorRole: user.role,
      actorName: user.name,
      action: 'PLATFORM_SETTINGS_UPDATED',
      targetType: 'SETTINGS',
      targetId: 'general',
      targetName: 'Platform settings',
      metadata: { changed: Object.keys(changes) },
    });
    return next;
  }
}
