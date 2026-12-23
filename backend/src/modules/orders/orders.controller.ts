import { Controller, Get, Query } from '@nestjs/common';
import { CurrentUser, RequireAccess } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';
import { OrdersService } from './orders.service';

@Controller('orders')
export class OrdersController {
  constructor(private readonly ordersService: OrdersService) {}

  @RequireAccess({ platform: 'shops.view', shop: ['orders.view', 'customers.view'] })
  @Get()
  async list(
    @CurrentUser() user: AuthUser,
    @Query('shopId') shopId?: string,
    @Query('customerId') customerId?: string,
    @Query('orderNumber') orderNumber?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.ordersService.list(user, {
      shopId,
      customerId,
      orderNumber,
      cursor,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @RequireAccess({ platform: 'shops.view', shop: ['analytics.view', 'dashboard.view'] })
  @Get('analytics')
  async analytics(
    @CurrentUser() user: AuthUser,
    @Query('shopId') shopId?: string,
    @Query('days') days?: string,
  ) {
    return this.ordersService.getAnalytics(
      user,
      shopId,
      days ? Number(days) : undefined,
    );
  }
}
