import { Controller, Get, Query } from '@nestjs/common';
import { RequireAccess } from '../../common/decorators/auth.decorators';
import { AnalyticsService } from './analytics.service';
import { PlatformAnalyticsQuery, PlatformCustomersQuery } from './dto/analytics.dto';

@Controller('analytics')
export class AnalyticsController {
  constructor(private readonly analytics: AnalyticsService) {}

  @RequireAccess({ platform: 'analytics.view' })
  @Get('platform')
  platform(@Query() query: PlatformAnalyticsQuery) {
    return this.analytics.platform(query.days);
  }

  @RequireAccess({ platform: ['dashboard.view', 'analytics.view'] })
  @Get('platform/summary')
  summary() {
    return this.analytics.summary();
  }

  @RequireAccess({ platform: 'analytics.view' })
  @Get('platform/customers')
  customers(@Query() query: PlatformCustomersQuery) {
    return this.analytics.customers(query);
  }
}
