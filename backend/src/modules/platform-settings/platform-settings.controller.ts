import { Body, Controller, Get, Patch } from '@nestjs/common';
import { CurrentUser, RequireAccess } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';
import { UpdatePlatformSettingsDto } from './platform-settings.dto';
import { PlatformSettingsService } from './platform-settings.service';

@Controller('platform-settings')
export class PlatformSettingsController {
  constructor(private readonly settings: PlatformSettingsService) {}

  @RequireAccess({ platform: 'settings.view' })
  @Get()
  get() {
    return this.settings.get();
  }

  @Get('support')
  support() {
    return this.settings.support();
  }

  @RequireAccess({ platform: 'settings.edit' })
  @Patch()
  update(@CurrentUser() user: AuthUser, @Body() dto: UpdatePlatformSettingsDto) {
    return this.settings.update(user, dto);
  }
}
