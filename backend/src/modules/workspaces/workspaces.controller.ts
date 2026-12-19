import {
  Body,
  Controller,
  Get,
  Param,
  Patch,
  Post,
  UseGuards,
} from "@nestjs/common";
import { ApiBearerAuth, ApiTags } from "@nestjs/swagger";

import { CurrentUser } from "../auth/current-user.decorator";
import { JwtAccessGuard } from "../auth/jwt-access.guard";
import {
  ChangeRoleDto,
  CreateWorkspaceDto,
  InviteMemberDto,
} from "./workspaces.dto";
import { WorkspacesService } from "./workspaces.service";

@ApiBearerAuth()
@ApiTags("workspaces")
@UseGuards(JwtAccessGuard)
@Controller("workspaces")
export class WorkspacesController {
  constructor(private readonly workspaces: WorkspacesService) {}

  @Get("mine")
  mine(@CurrentUser() user: CurrentUser) {
    return this.workspaces.myWorkspaces(user.userId);
  }

  @Post()
  create(@CurrentUser() user: CurrentUser, @Body() dto: CreateWorkspaceDto) {
    return this.workspaces.create(user.userId, dto);
  }

  @Post("join/:code")
  joinByCode(@CurrentUser() user: CurrentUser, @Param("code") code: string) {
    return this.workspaces.joinByCode(user.userId, code);
  }

  @Patch(":workspaceId/code")
  regenerateCode(
    @CurrentUser() user: CurrentUser,
    @Param("workspaceId") workspaceId: string,
  ) {
    return this.workspaces.regenerateCode(user.userId, workspaceId);
  }

  @Get(":workspaceId/members")
  members(
    @CurrentUser() user: CurrentUser,
    @Param("workspaceId") workspaceId: string,
  ) {
    return this.workspaces.members(user.userId, workspaceId);
  }

  @Patch(":workspaceId/members/:memberId/role")
  changeRole(
    @CurrentUser() user: CurrentUser,
    @Param("workspaceId") workspaceId: string,
    @Param("memberId") memberId: string,
    @Body() dto: ChangeRoleDto,
  ) {
    return this.workspaces.changeRole(user.userId, workspaceId, memberId, dto);
  }

  @Patch(":workspaceId/members/:memberId/suspend")
  suspend(
    @CurrentUser() user: CurrentUser,
    @Param("workspaceId") workspaceId: string,
    @Param("memberId") memberId: string,
  ) {
    return this.workspaces.suspend(user.userId, workspaceId, memberId);
  }

  @Post(":workspaceId/invitations")
  invite(
    @CurrentUser() user: CurrentUser,
    @Param("workspaceId") workspaceId: string,
    @Body() dto: InviteMemberDto,
  ) {
    return this.workspaces.invite(user.userId, workspaceId, dto);
  }
}
