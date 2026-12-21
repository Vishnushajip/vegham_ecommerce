import { Controller, Get, Query } from '@nestjs/common';
import { CategoriesService } from './categories.service';
import { Public } from '../../common/decorators/auth.decorators';

@Controller('categories')
export class CategoriesController {
  constructor(private readonly categoriesService: CategoriesService) {}

  @Public()
  @Get()
  async list(@Query('type') type?: string) {
    const normalized =
      type === 'SHOP' || type === 'PRODUCT' ? type : undefined;
    return this.categoriesService.list(normalized);
  }
}
