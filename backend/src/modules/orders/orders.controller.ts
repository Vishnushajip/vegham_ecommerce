import { Controller, Get, Query } from '@nestjs/common';
import { CurrentUser, Roles } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';
import { OrdersService } from './orders.service';

@Controller('orders')
@Roles(UserRole.ADMIN, UserRole.SHOP_OWNER, UserRole.SHOP_STAFF)
export class OrdersController {
  constructor(private readonly ordersService: OrdersService) {}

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
