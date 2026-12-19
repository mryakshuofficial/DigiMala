import { Body, Controller, Get, Post, UseGuards } from "@nestjs/common";
import { ApiBearerAuth, ApiTags } from "@nestjs/swagger";

import { CurrentUser } from "../auth/current-user.decorator";
import { JwtAccessGuard } from "../auth/jwt-access.guard";
import { SyncService } from "./sync.service";

@ApiBearerAuth()
@ApiTags("sync")
@UseGuards(JwtAccessGuard)
@Controller("sync")
export class SyncController {
  constructor(private readonly sync: SyncService) {}

  @Get("initial")
  initial(@CurrentUser() user: CurrentUser) {
    return this.sync.initialSnapshot(user.userId);
  }

  @Post("operations")
  operations(
    @CurrentUser() user: CurrentUser,
    @Body() body: Record<string, unknown>,
  ) {
    return this.sync.acceptOperation(user.userId, body);
  }
}
