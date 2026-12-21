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
import {
  CreateShopDto,
  RejectShopDto,
  SetShopActiveDto,
  UpdateShopDto,
} from './dto/shop.dto';
import { CurrentUser, Roles } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';

@Controller('shops')
export class ShopsController {
  constructor(private readonly shopsService: ShopsService) {}

  @Roles(UserRole.ADMIN)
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

  @Roles(UserRole.ADMIN)
  @Post()
  async createByAdmin(
    @CurrentUser() user: AuthUser,
    @Body() dto: CreateShopDto,
  ) {
    return this.shopsService.createByAdmin(user, dto);
  }

  @Patch(':id')
  async update(
    @Param('id') id: string,
    @Body() dto: UpdateShopDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.shopsService.update(id, dto, user);
  }

  @Roles(UserRole.ADMIN)
  @Patch(':id/approve')
  async approve(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.shopsService.approve(id, user);
  }

  @Roles(UserRole.ADMIN)
  @Patch(':id/reject')
  async reject(
    @Param('id') id: string,
    @Body() dto: RejectShopDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.shopsService.reject(id, user, dto.reason);
  }

  @Roles(UserRole.ADMIN)
  @Patch(':id/active')
  async setActive(
    @Param('id') id: string,
    @Body() dto: SetShopActiveDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.shopsService.setActive(id, user, dto.isActive);
  }
}
