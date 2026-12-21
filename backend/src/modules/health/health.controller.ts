import { Controller, Get } from '@nestjs/common';
import { Public } from '../../common/decorators/auth.decorators';

@Controller('health')
export class HealthController {
  @Public()
  @Get()
  check() {
    return {
      status: 'ok',
      service: 'vegham-api',
      timestamp: new Date().toISOString(),
    };
  }
}
