import { Controller, Get, Query } from '@nestjs/common';
import { AuditService } from './audit.service';
import { CurrentUser, RequireAccess } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';
import { resolveTenantShopId } from '../../common/utils/shop-access';

@Controller('audit-logs')
export class AuditController {
  constructor(private readonly auditService: AuditService) {}

  @RequireAccess({ platform: 'audit.view', shop: 'audit.view' })
  @Get()
  async list(
    @CurrentUser() user: AuthUser,
    @Query('shopId') shopId?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    const parsed = limit ? Number(limit) : undefined;
    const scopedShopId =
      user.role === UserRole.ADMIN
        ? shopId || undefined
        : resolveTenantShopId(user, shopId);
    return this.auditService.list({
      shopId: scopedShopId,
      cursor,
      limit: Number.isFinite(parsed) ? parsed : undefined,
    });
  }
}
