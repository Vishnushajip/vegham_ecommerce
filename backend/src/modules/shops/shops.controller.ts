import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { ShopsService } from './shops.service';
import { ShopAdministrationService } from './shop-administration.service';
import {
  CreateShopDto,
  DeleteShopDto,
  RejectShopDto,
  SetShopActiveDto,
  UpdateShopDto,
  UpdateShopOwnerDto,
} from './dto/shop.dto';
import {
  CurrentUser,
  RequireAccess,
  Roles,
} from '../../common/decorators/auth.decorators';
import { assertAccess } from '../../common/utils/access';
import { UserRole } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';

@Controller('shops')
export class ShopsController {
  constructor(
    private readonly shopsService: ShopsService,
    private readonly administration: ShopAdministrationService,
  ) {}

  @RequireAccess({ platform: 'shops.view' })
  @Get()
  async list(
    @Query('categoryId') categoryId?: string,
    @Query('deliveryZone') deliveryZone?: string,
    @Query('approvalStatus') approvalStatus?: string,
    @Query('isActive') isActive?: string,
    @Query('search') search?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.shopsService.list({
      categoryId,
      deliveryZone,
      approvalStatus,
      isActive,
      search,
      cursor,
      limit: limit ? Number(limit) : undefined,
    });
  }

  @Get('me')
  async myShop(@CurrentUser() user: AuthUser) {
    return this.shopsService.getMyShop(user);
  }

  @RequireAccess({
    platform: 'shops.view',
    shop: ['dashboard.view', 'profile.view', 'settings.view'],
  })
  @Get(':id')
  async getById(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.shopsService.getById(id, user);
  }

  @Roles(UserRole.SHOP_OWNER)
  @Post('register')
  async registerByOwner(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateShopDto,
  ) {
    return this.shopsService.registerByOwner(user, dto);
  }

  @RequireAccess({ platform: 'shops.create' })
  @Post()
  async createByAdmin(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateShopDto,
  ) {
    return this.shopsService.createByAdmin(user, dto);
  }

  @RequireAccess({ platform: 'shops.edit', shop: 'settings.edit' })
  @Patch(':id')
  async update(
    @Param('id') id: string,
    @Body() dto: UpdateShopDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.shopsService.update(id, dto, user);
  }

  @RequireAccess({ platform: 'shops.approve' })
  @Patch(':id/approve')
  async approve(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.shopsService.approve(id, user);
  }

  @RequireAccess({ platform: 'shops.reject' })
  @Patch(':id/reject')
  async reject(
    @Param('id') id: string,
    @Body() dto: RejectShopDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.shopsService.reject(id, user, dto.reason);
  }

  @RequireAccess({ platform: ['shops.activate', 'shops.deactivate'] })
  @Patch(':id/active')
  async setActive(
    @Param('id') id: string,
    @Body() dto: SetShopActiveDto,
    @CurrentUser() user: AuthUser,
  ) {
    assertAccess(user, {
      platform: dto.isActive ? 'shops.activate' : 'shops.deactivate',
    });
    return this.shopsService.setActive(id, user, dto.isActive);
  }

  @RequireAccess({ platform: 'shops.manage' })
  @Get(':id/owner')
  async owner(@Param('id') id: string) {
    return this.administration.getOwner(id);
  }

  @RequireAccess({ platform: 'shops.manage' })
  @Patch(':id/owner')
  async updateOwner(
    @Param('id') id: string,
    @Body() dto: UpdateShopOwnerDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.administration.updateOwner(id, dto, user);
  }

  @RequireAccess({ platform: 'shops.delete' })
  @Post(':id/delete')
  async remove(
    @Param('id') id: string,
    @Body() dto: DeleteShopDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.administration.deleteShop(id, dto, user);
  }
}
