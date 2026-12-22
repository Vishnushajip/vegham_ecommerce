import { Controller, Get, Param, Query } from '@nestjs/common';
import { CurrentUser, Roles } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';
import { CustomersService } from './customers.service';

@Controller('customers')
@Roles(UserRole.ADMIN, UserRole.SHOP_OWNER, UserRole.SHOP_STAFF)
export class CustomersController {
  constructor(private readonly customersService: CustomersService) {}

  @Get()
  async list(
    @CurrentUser() user: AuthUser,
    @Query('shopId') shopId?: string,
    @Query('search') search?: string,
    @Query('isOnline') isOnline?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.customersService.list(user, {
      shopId,
      search,
      isOnline,
      cursor,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get(':customerId')
  async getById(
    @CurrentUser() user: AuthUser,
    @Param('customerId') customerId: string,
    @Query('shopId') shopId?: string,
  ) {
    return this.customersService.getById(user, customerId, shopId);
  }
}
