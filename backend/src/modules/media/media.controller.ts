import { Controller, Get, UseGuards } from "@nestjs/common";
import { ApiBearerAuth, ApiTags } from "@nestjs/swagger";

import { JwtAccessGuard } from "../auth/jwt-access.guard";

@ApiBearerAuth()
@ApiTags("media")
@UseGuards(JwtAccessGuard)
@Controller("media")
export class MediaController {
  @Get("capabilities")
  capabilities() {
    return {
      directUpload: false,
      objectStorageConfigured: false,
      message: "object_storage_not_configured",
    };
  }
}
