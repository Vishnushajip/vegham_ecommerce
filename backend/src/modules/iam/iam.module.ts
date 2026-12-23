import { Global, Module } from '@nestjs/common';
import { AccessResolverService } from './access-resolver.service';
import { IamController } from './iam.controller';
import { MembersService } from './members.service';
import { RolesService } from './roles.service';

@Global()
@Module({
  controllers: [IamController],
  providers: [AccessResolverService, RolesService, MembersService],
  exports: [AccessResolverService, RolesService, MembersService],
})
export class IamModule {}
