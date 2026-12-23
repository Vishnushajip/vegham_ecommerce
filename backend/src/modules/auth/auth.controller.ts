import { Body, Controller, Get, Headers, Patch, Post } from '@nestjs/common';
import { AuthService } from './auth.service';
import { RegisterOwnerDto } from './dto/register-owner.dto';
import {
  AllowPendingPasswordChange,
  CurrentUser,
  Public,
} from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';
import {
  ChangePasswordDto,
  UpdateOwnProfileDto,
  UpdatePreferencesDto,
} from '../iam/dto/iam.dto';

@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Public()
  @Post('register-owner')
  async registerOwner(
    @Headers('authorization') authHeader: string | undefined,
    @Body() dto: RegisterOwnerDto,
  ) {
    return this.authService.registerOwnerFromToken(authHeader, dto);
  }

  @AllowPendingPasswordChange()
  @Get('me')
  async me(@CurrentUser() user: AuthUser) {
    return this.authService.getProfile(user);
  }

  @Patch('me')
  async updateMe(@CurrentUser() user: AuthUser, @Body() dto: UpdateOwnProfileDto) {
    return this.authService.updateOwnProfile(user, dto);
  }

  @Patch('me/preferences')
  async updatePreferences(
    @CurrentUser() user: AuthUser,
    @Body() dto: UpdatePreferencesDto,
  ) {
    return this.authService.updatePreferences(user, dto);
  }

  @AllowPendingPasswordChange()
  @Post('change-password')
  async changePassword(@CurrentUser() user: AuthUser, @Body() dto: ChangePasswordDto) {
    return this.authService.changePassword(user, dto);
  }

  @AllowPendingPasswordChange()
  @Post('session')
  async session(@CurrentUser() user: AuthUser) {
    return this.authService.recordSignIn(user);
  }

  @AllowPendingPasswordChange()
  @Post('logout')
  async logout(@CurrentUser() user: AuthUser) {
    return this.authService.revokeSession(user);
  }
}
