import { Controller, Get, Post } from '@nestjs/common';
import { DashboardService } from './dashboard.service';
import { RequireAccess } from '../../common/decorators/auth.decorators';

@Controller('dashboard')
export class DashboardController {
  constructor(private readonly dashboardService: DashboardService) {}

  @RequireAccess({ platform: 'dashboard.view' })
  @Get()
  async getStats() {
    return this.dashboardService.getStats();
  }

  @RequireAccess({ platform: 'dashboard.manage' })
  @Post('recompute')
  async recompute() {
    return this.dashboardService.recomputeStats();
  }
}
