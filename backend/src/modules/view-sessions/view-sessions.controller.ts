import { Controller, Headers, Param, Post } from '@nestjs/common';
import {
  CurrentUser,
  RequireAccess,
  Roles,
  ViewSessionControl,
} from '../../common/decorators/auth.decorators';
import { UserRole, VIEW_SESSION_HEADER } from '../../common/constants/domain.constants';
import { AuthUser } from '../../common/types/api.types';
import { ViewSessionsService } from './view-sessions.service';

@Controller('shops')
export class ViewSessionsController {
  constructor(private readonly sessions: ViewSessionsService) {}

  @ViewSessionControl()
  @Roles(UserRole.ADMIN)
  @Post('view-session/end')
  end(
    @CurrentUser() user: AuthUser,
    @Headers(VIEW_SESSION_HEADER) token?: string,
  ) {
    return this.sessions.end(user, token);
  }

  @ViewSessionControl()
  @RequireAccess({ platform: 'shops.manage' })
  @Post(':id/view-session')
  start(@CurrentUser() user: AuthUser, @Param('id') id: string) {
    return this.sessions.start(user, id);
  }
}
