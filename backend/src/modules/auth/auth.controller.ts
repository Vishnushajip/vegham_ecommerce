import { Body, Controller, Get, Headers, Post } from '@nestjs/common';
import { AuthService } from './auth.service';
import { RegisterOwnerDto } from './dto/register-owner.dto';
import { CurrentUser, Public } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';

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

  @Get('me')
  async me(@CurrentUser() user: AuthUser) {
    return this.authService.getProfile(user);
  }

  @Post('logout')
  async logout(@CurrentUser() user: AuthUser) {
    return this.authService.revokeSession(user);
  }
}
