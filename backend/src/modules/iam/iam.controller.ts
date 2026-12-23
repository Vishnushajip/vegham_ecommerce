import { Body, Controller, Delete, Get, Param, Patch, Post, Query } from '@nestjs/common';
import { CurrentUser, RequireAccess } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';
import {
  CreateMemberDto,
  CreateRoleDto,
  DeleteRoleDto,
  DuplicateRoleDto,
  MemberListQuery,
  RoleListQuery,
  UpdateMemberDto,
  UpdateRoleDto,
} from './dto/iam.dto';
import { iamContextFor } from './iam-context';
import { MembersService } from './members.service';
import { RolesService } from './roles.service';

const roleAccess = (action: string) => ({
  platform: `roles.${action}`,
  shop: `roles.${action}`,
});
const memberAccess = (action: string | string[]) => {
  const actions = Array.isArray(action) ? action : [action];
  return {
    platform: actions.map((a) => `users.${a}`),
    shop: actions.map((a) => `employees.${a}`),
  };
};

@Controller('iam')
export class IamController {
  constructor(
    private readonly roles: RolesService,
    private readonly members: MembersService,
  ) {}

  @RequireAccess({
    platform: ['roles.view', 'users.view'],
    shop: ['roles.view', 'employees.view'],
  })
  @Get('catalog')
  catalog(@CurrentUser() user: AuthUser) {
    return this.roles.catalog(iamContextFor(user));
  }

  @RequireAccess({
    platform: ['roles.view', 'users.view'],
    shop: ['roles.view', 'employees.view'],
  })
  @Get('roles')
  listRoles(@CurrentUser() user: AuthUser, @Query() query: RoleListQuery) {
    return this.roles.list(iamContextFor(user), query);
  }

  @RequireAccess(roleAccess('view'))
  @Get('roles/:id')
  getRole(@CurrentUser() user: AuthUser, @Param('id') id: string) {
    return this.roles.get(iamContextFor(user), id);
  }

  @RequireAccess(roleAccess('view'))
  @Get('roles/:id/members')
  roleMembers(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
    @Query() query: MemberListQuery,
  ) {
    return this.members.list(iamContextFor(user), { ...query, roleId: id });
  }

  @RequireAccess(roleAccess('create'))
  @Post('roles')
  createRole(@CurrentUser() user: AuthUser, @Body() dto: CreateRoleDto) {
    return this.roles.create(iamContextFor(user), dto);
  }

  @RequireAccess(roleAccess('create'))
  @Post('roles/:id/duplicate')
  duplicateRole(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
    @Body() dto: DuplicateRoleDto,
  ) {
    return this.roles.duplicate(iamContextFor(user), id, dto);
  }

  @RequireAccess(roleAccess('edit'))
  @Patch('roles/:id')
  updateRole(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
    @Body() dto: UpdateRoleDto,
  ) {
    return this.roles.update(iamContextFor(user), id, dto);
  }

  @RequireAccess(roleAccess('delete'))
  @Post('roles/:id/delete')
  deleteRole(
    @CurrentUser() user: AuthUser,
    @Param('id') id: string,
    @Body() dto: DeleteRoleDto,
  ) {
    return this.roles.remove(iamContextFor(user), id, dto);
  }

  @RequireAccess(memberAccess('view'))
  @Get('members')
  listMembers(@CurrentUser() user: AuthUser, @Query() query: MemberListQuery) {
    return this.members.list(iamContextFor(user), query);
  }

  @RequireAccess(memberAccess('view'))
  @Get('members/:uid')
  getMember(@CurrentUser() user: AuthUser, @Param('uid') uid: string) {
    return this.members.get(iamContextFor(user), uid);
  }

  @RequireAccess(memberAccess('create'))
  @Post('members')
  createMember(@CurrentUser() user: AuthUser, @Body() dto: CreateMemberDto) {
    return this.members.create(iamContextFor(user), dto);
  }

  @RequireAccess(memberAccess(['edit', 'activate', 'deactivate']))
  @Patch('members/:uid')
  updateMember(
    @CurrentUser() user: AuthUser,
    @Param('uid') uid: string,
    @Body() dto: UpdateMemberDto,
  ) {
    return this.members.update(iamContextFor(user), uid, dto);
  }

  @RequireAccess(memberAccess('manage'))
  @Post('members/:uid/reset-password')
  resetPassword(@CurrentUser() user: AuthUser, @Param('uid') uid: string) {
    return this.members.resetPassword(iamContextFor(user), uid);
  }

  @RequireAccess(memberAccess('manage'))
  @Post('members/:uid/revoke-sessions')
  revokeSessions(@CurrentUser() user: AuthUser, @Param('uid') uid: string) {
    return this.members.revokeSessions(iamContextFor(user), uid);
  }

  @RequireAccess(memberAccess('delete'))
  @Delete('members/:uid')
  removeMember(@CurrentUser() user: AuthUser, @Param('uid') uid: string) {
    return this.members.remove(iamContextFor(user), uid);
  }
}
