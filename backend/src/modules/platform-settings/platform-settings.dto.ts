import { Transform } from 'class-transformer';
import { IsEmail, IsOptional, IsString, Matches, MaxLength, MinLength, ValidateIf } from 'class-validator';

const trim = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim() : value;

export class UpdatePlatformSettingsDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(60)
  platformName?: string;

  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.trim().toLowerCase() : value))
  @ValidateIf((_, value) => value !== '')
  @IsEmail()
  @MaxLength(120)
  supportEmail?: string;

  @IsOptional()
  @Transform(({ value }) => (typeof value === 'string' ? value.replace(/[\s-]/g, '') : value))
  @ValidateIf((_, value) => value !== '')
  @Matches(/^\+?[0-9]{10,15}$/, { message: 'Support phone must contain 10 to 15 digits.' })
  supportPhone?: string;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(240)
  businessAddress?: string;
}
