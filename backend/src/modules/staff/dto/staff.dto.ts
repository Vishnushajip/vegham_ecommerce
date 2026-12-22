import {
  ArrayNotEmpty,
  IsArray,
  IsEmail,
  IsEnum,
  IsIn,
  IsOptional,
  IsString,
  MinLength,
} from 'class-validator';
import {
  AccountStatus,
  SHOP_PAGE_PERMISSIONS,
  ShopPagePermission,
} from '../../../common/constants/domain.constants';

export class CreateStaffDto {
  @IsString()
  @MinLength(2)
  name!: string;

  @IsOptional()
  @IsEmail()
  email?: string;

  @IsOptional()
  @IsString()
  mobileNumber?: string;

  @IsString()
  @MinLength(2)
  staffRole!: string;

  @IsArray()
  @ArrayNotEmpty()
  @IsIn(SHOP_PAGE_PERMISSIONS, { each: true })
  allowedPages!: ShopPagePermission[];

  @IsOptional()
  @IsString()
  @MinLength(8)
  password?: string;

  @IsOptional()
  @IsString()
  shopId?: string;
}

export class UpdateStaffDto {
  @IsOptional()
  @IsString()
  @MinLength(2)
  name?: string;

  @IsOptional()
  @IsEmail()
  email?: string;

  @IsOptional()
  @IsString()
  mobileNumber?: string;

  @IsOptional()
  @IsString()
  @MinLength(2)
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
  password?: string;
}
