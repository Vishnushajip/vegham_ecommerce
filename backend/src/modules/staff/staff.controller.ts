import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
} from '@nestjs/common';
import { CurrentUser, RequireAccess, Roles } from '../../common/decorators/auth.decorators';
import { UserRole } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';
import { CreateStaffDto, UpdateStaffDto } from './dto/staff.dto';
import { StaffService } from './staff.service';

@Controller('staff')
@Roles(UserRole.ADMIN, UserRole.SHOP_OWNER)
export class StaffController {
  constructor(private readonly staffService: StaffService) {}

  @RequireAccess({ platform: 'shops.view', shop: 'employees.view' })
  @Get()
  async list(
    @CurrentUser() user: AuthUser,
    @Query('shopId') shopId?: string,
  ) {
    return this.staffService.list(user, shopId);
  }

  @RequireAccess({ platform: 'shops.edit', shop: 'employees.create' })
  @Post()
  async create(@CurrentUser() user: AuthUser, @Body() dto: CreateStaffDto) {
    return this.staffService.create(user, dto);
  }

  @RequireAccess({ platform: 'shops.edit', shop: 'employees.edit' })
  @Patch(':uid')
  async update(
    @Param('uid') uid: string,
    @CurrentUser() user: AuthUser,
    @Body() dto: UpdateStaffDto,
  ) {
    return this.staffService.update(uid, user, dto);
  }

  @RequireAccess({ platform: 'shops.edit', shop: 'employees.manage' })
  @Post(':uid/reset-password')
  async resetPassword(
    @Param('uid') uid: string,
    @CurrentUser() user: AuthUser,
  ) {
    return this.staffService.resetPassword(uid, user);
  }

  @RequireAccess({ platform: 'shops.edit', shop: 'employees.delete' })
  @Delete(':uid')
  async remove(@Param('uid') uid: string, @CurrentUser() user: AuthUser) {
    return this.staffService.remove(uid, user);
  }
}
