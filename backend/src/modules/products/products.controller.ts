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
import { ProductsService } from './products.service';
import {
  CreateProductDto,
  SetProductAvailabilityDto,
  UpdateProductDto,
} from './dto/product.dto';
import { CurrentUser, RequireAccess } from '../../common/decorators/auth.decorators';
import { assertAccess } from '../../common/utils/access';
import { AuthUser } from '../../common/types/api.types';

@Controller('products')
export class ProductsController {
  constructor(private readonly productsService: ProductsService) {}

  @RequireAccess({ platform: 'products.view', shop: ['products.view', 'dashboard.view'] })
  @Get()
  async list(
    @CurrentUser() user: AuthUser,
    @Query('shopId') shopId?: string,
    @Query('categoryId') categoryId?: string,
    @Query('isAvailable') isAvailable?: string,
    @Query('search') search?: string,
    @Query('cursor') cursor?: string,
    @Query('limit') limit?: string,
  ) {
    return this.productsService.list(
      {
        shopId,
        categoryId,
        isAvailable,
        search,
        cursor,
        limit: limit ? Number(limit) : undefined,
      },
      user,
    );
  }

  @RequireAccess({ platform: 'products.view', shop: 'products.view' })
  @Get(':id')
  async getById(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.productsService.getById(id, user);
  }

  @RequireAccess({ platform: 'products.create', shop: 'products.create' })
  @Post()
  async create(@Body() dto: CreateProductDto, @CurrentUser() user: AuthUser) {
    return this.productsService.create(dto, user);
  }

  @RequireAccess({ platform: 'products.edit', shop: 'products.edit' })
  @Patch(':id')
  async update(
    @Param('id') id: string,
    @Body() dto: UpdateProductDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.productsService.update(id, dto, user);
  }

  @RequireAccess({
    platform: ['products.activate', 'products.deactivate'],
    shop: ['products.activate', 'products.deactivate'],
  })
  @Patch(':id/availability')
  async setAvailability(
    @Param('id') id: string,
    @Body() dto: SetProductAvailabilityDto,
    @CurrentUser() user: AuthUser,
  ) {
    const needed = dto.isAvailable ? 'products.activate' : 'products.deactivate';
    assertAccess(user, { platform: needed, shop: needed });
    return this.productsService.setAvailability(id, dto.isAvailable, user);
  }

  @RequireAccess({ platform: 'products.delete', shop: 'products.delete' })
  @Delete(':id')
  async remove(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.productsService.remove(id, user);
  }
}
