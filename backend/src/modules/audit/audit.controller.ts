import { Controller, Get, Query } from '@nestjs/common';
import { AuditService } from './audit.service';
import { Roles } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';

@Controller('audit-logs')
export class AuditController {
  constructor(private readonly auditService: AuditService) {}

  @Roles(UserRole.ADMIN)
  @Get()
  async getRecent(@Query('limit') limit?: string) {
    const parsed = limit ? Number(limit) : 20;
    return this.auditService.listRecent(Number.isFinite(parsed) ? parsed : 20);
  }
}
