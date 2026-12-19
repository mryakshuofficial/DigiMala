import { Controller, Get, UseGuards } from "@nestjs/common";
import { ApiBearerAuth, ApiTags } from "@nestjs/swagger";

import { CurrentUser } from "../auth/current-user.decorator";
import { JwtAccessGuard } from "../auth/jwt-access.guard";
import { AdminService } from "./admin.service";

@ApiBearerAuth()
@ApiTags("admin")
@UseGuards(JwtAccessGuard)
@Controller("admin")
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  @Get("platform/overview")
  platformOverview(@CurrentUser() user: CurrentUser) {
    return this.admin.platformOverview(user);
  }

  @Get("audit-logs")
  auditLogs(@CurrentUser() user: CurrentUser) {
    return this.admin.auditLogs(user);
  }
}
