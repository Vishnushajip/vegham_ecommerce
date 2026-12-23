import { Global, Module } from '@nestjs/common';
import { ViewSessionsController } from './view-sessions.controller';
import { ViewSessionsService } from './view-sessions.service';

@Global()
@Module({
  controllers: [ViewSessionsController],
  providers: [ViewSessionsService],
  exports: [ViewSessionsService],
})
export class ViewSessionsModule {}
