import {
  ArrayNotEmpty,
  IsArray,
  IsEnum,
  IsIn,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
  MinLength,
} from 'class-validator';
import {
  AccountStatus,
  SHOP_PAGE_PERMISSIONS,
  ShopPagePermission,
  STAFF_USERNAME_PATTERN,
} from '../../../common/constants/domain.constants';

const USERNAME_MESSAGE =
  'Username must be 3-30 characters: lowercase letters, numbers, dot, dash or underscore.';

export class CreateStaffDto {
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  name!: string;

  @IsOptional()
  @IsString()
  @Matches(STAFF_USERNAME_PATTERN, { message: USERNAME_MESSAGE })
  username?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  mobileNumber?: string;

  @IsString()
  @MinLength(2)
  @MaxLength(40)
  staffRole!: string;

  @IsArray()
  @ArrayNotEmpty()
  @IsIn(SHOP_PAGE_PERMISSIONS, { each: true })
  allowedPages!: ShopPagePermission[];

  @IsOptional()
  @IsString()
  @MinLength(8)
  @MaxLength(64)
  password?: string;

  @IsOptional()
  @IsString()
  shopId?: string;
}

export class UpdateStaffDto {
  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  name?: string;

  @IsOptional()
  @IsString()
  @Matches(STAFF_USERNAME_PATTERN, { message: USERNAME_MESSAGE })
  username?: string;

  @IsOptional()
  @IsString()
  @MaxLength(20)
  mobileNumber?: string;

  @IsOptional()
  @IsString()
  @MinLength(2)
  @MaxLength(40)
  staffRole?: string;

  @IsOptional()
  @IsArray()
  @ArrayNotEmpty()
  @IsIn(SHOP_PAGE_PERMISSIONS, { each: true })
  allowedPages?: ShopPagePermission[];

  @IsOptional()
  @IsEnum(AccountStatus)
  accountStatus?: AccountStatus;

  @IsOptional()
  @IsString()
  @MinLength(8)
  @MaxLength(64)
  password?: string;
}
