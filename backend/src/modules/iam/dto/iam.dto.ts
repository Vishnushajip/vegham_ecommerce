import { Transform } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsBoolean,
  IsEmail,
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
  PASSWORD_POLICY_MESSAGE,
  PASSWORD_POLICY_PATTERN,
  STAFF_USERNAME_PATTERN,
} from '../../../common/constants/domain.constants';

const trim = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim() : value;
const lowerTrim = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.trim().toLowerCase() : value;
const USERNAME_MESSAGE =
  'Username must be 3-30 characters: lowercase letters, numbers, dot, dash or underscore.';
const MOBILE_PATTERN = /^\+?[0-9]{10,15}$/;
const MOBILE_MESSAGE = 'Mobile number must contain 10 to 15 digits.';
const normalizeMobile = ({ value }: { value: unknown }) =>
  typeof value === 'string' ? value.replace(/[\s-]/g, '').trim() : value;

export class RoleListQuery {
  @IsOptional()
  @IsString()
  @MaxLength(60)
  search?: string;

  @IsOptional()
  @IsIn(['active', 'inactive', 'all'])
  status?: 'active' | 'inactive' | 'all';
}

export class CreateRoleDto {
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(40)
  name!: string;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(240)
  description?: string;

  @IsArray()
  @ArrayMaxSize(200)
  @IsString({ each: true })
  permissions!: string[];

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class UpdateRoleDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(40)
  name?: string;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(240)
  description?: string;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(200)
  @IsString({ each: true })
  permissions?: string[];

  @IsOptional()
  @IsBoolean()
  isActive?: boolean;
}

export class DuplicateRoleDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(40)
  name?: string;
}

export class DeleteRoleDto {
  @IsOptional()
  @IsString()
  @MaxLength(128)
  reassignToRoleId?: string;

  @IsOptional()
  @IsBoolean()
  removeFromMembers?: boolean;
}

export class MemberListQuery {
  @IsOptional()
  @IsString()
  @MaxLength(80)
  search?: string;

  @IsOptional()
  @IsIn(['ACTIVE', 'SUSPENDED'])
  status?: AccountStatus;

  @IsOptional()
  @IsString()
  @MaxLength(128)
  roleId?: string;

  @IsOptional()
  @IsString()
  @MaxLength(400)
  cursor?: string;

  @IsOptional()
  @Transform(({ value }) => (value === undefined ? undefined : Number(value)))
  limit?: number;
}

export class CreateMemberDto {
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  name!: string;

  @IsOptional()
  @Transform(lowerTrim)
  @IsEmail()
  @MaxLength(120)
  email?: string;

  @IsOptional()
  @Transform(normalizeMobile)
  @Matches(MOBILE_PATTERN, { message: MOBILE_MESSAGE })
  mobileNumber?: string;

  @IsOptional()
  @Transform(lowerTrim)
  @Matches(STAFF_USERNAME_PATTERN, { message: USERNAME_MESSAGE })
  username?: string;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(60)
  jobTitle?: string;

  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  roleIds!: string[];
}

export class UpdateMemberDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  name?: string;

  @IsOptional()
  @Transform(lowerTrim)
  @IsEmail()
  @MaxLength(120)
  email?: string;

  @IsOptional()
  @Transform(normalizeMobile)
  @Matches(MOBILE_PATTERN, { message: MOBILE_MESSAGE })
  mobileNumber?: string;

  @IsOptional()
  @Transform(lowerTrim)
  @Matches(STAFF_USERNAME_PATTERN, { message: USERNAME_MESSAGE })
  username?: string;

  @IsOptional()
  @Transform(trim)
  @IsString()
  @MaxLength(60)
  jobTitle?: string;

  @IsOptional()
  @IsArray()
  @ArrayMaxSize(10)
  @IsString({ each: true })
  roleIds?: string[];

  @IsOptional()
  @IsEnum(AccountStatus)
  accountStatus?: AccountStatus;
}

export class ChangePasswordDto {
  @IsString()
  @Matches(PASSWORD_POLICY_PATTERN, { message: PASSWORD_POLICY_MESSAGE })
  newPassword!: string;
}

export class UpdateOwnProfileDto {
  @IsOptional()
  @Transform(trim)
  @IsString()
  @MinLength(2)
  @MaxLength(80)
  name?: string;

  @IsOptional()
  @Transform(normalizeMobile)
  @Matches(MOBILE_PATTERN, { message: MOBILE_MESSAGE })
  mobileNumber?: string;
}

export class UpdatePreferencesDto {
  @IsOptional()
  @IsBoolean()
  sidebarCollapsed?: boolean;

  @IsOptional()
  @IsBoolean()
  reduceMotion?: boolean;
}
