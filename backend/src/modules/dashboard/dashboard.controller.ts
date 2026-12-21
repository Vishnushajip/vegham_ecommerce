import { Controller, Get, Post } from '@nestjs/common';
import { DashboardService } from './dashboard.service';
import { Roles } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';

@Controller('dashboard')
export class DashboardController {
  constructor(private readonly dashboardService: DashboardService) {}

  @Roles(UserRole.ADMIN)
  @Get()
  async getStats() {
    return this.dashboardService.getStats();
  }

  @Roles(UserRole.ADMIN)
  @Post('recompute')
  async recompute() {
    return this.dashboardService.recomputeStats();
  }
}
