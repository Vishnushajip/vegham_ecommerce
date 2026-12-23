import { Module } from '@nestjs/common';
import { ShopsService } from './shops.service';
import { ShopsController } from './shops.controller';
import { ShopAdministrationService } from './shop-administration.service';

@Module({
  controllers: [ShopsController],
  providers: [ShopsService, ShopAdministrationService],
  exports: [ShopsService],
})
export class ShopsModule {}
