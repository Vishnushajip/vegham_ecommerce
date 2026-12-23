import { Transform } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, Max, MaxLength, Min } from 'class-validator';

const toNumber = ({ value }: { value: unknown }) =>
  value === undefined || value === '' ? undefined : Number(value);

export class PlatformAnalyticsQuery {
  @IsOptional()
  @Transform(toNumber)
  @IsIn([7, 30, 90])
  days?: number;
}

export class PlatformCustomersQuery {
  @IsOptional()
  @IsString()
  @MaxLength(128)
  shopId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(80)
  search?: string;

  @IsOptional()
  @IsIn(['true', 'false'])
  isOnline?: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  cursor?: string;

  @IsOptional()
  @Transform(toNumber)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;
}
