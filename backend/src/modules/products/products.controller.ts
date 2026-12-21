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
import { CurrentUser } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';

@Controller('products')
export class ProductsController {
  constructor(private readonly productsService: ProductsService) {}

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

  @Get(':id')
  async getById(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.productsService.getById(id, user);
  }

  @Post()
  async create(@Body() dto: CreateProductDto, @CurrentUser() user: AuthUser) {
    return this.productsService.create(dto, user);
  }

  @Patch(':id')
  async update(
    @Param('id') id: string,
    @Body() dto: UpdateProductDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.productsService.update(id, dto, user);
  }

  @Patch(':id/availability')
  async setAvailability(
    @Param('id') id: string,
    @Body() dto: SetProductAvailabilityDto,
    @CurrentUser() user: AuthUser,
  ) {
    return this.productsService.setAvailability(id, dto.isAvailable, user);
  }

  @Delete(':id')
  async remove(@Param('id') id: string, @CurrentUser() user: AuthUser) {
    return this.productsService.remove(id, user);
  }
}
