import { Module } from "@nestjs/common";
import { ConfigModule } from "@nestjs/config";

import { AdminModule } from "./modules/admin/admin.module";
import { AuthModule } from "./modules/auth/auth.module";
import { MediaModule } from "./modules/media/media.module";
import { PrismaService } from "./modules/prisma/prisma.service";
import { SyncModule } from "./modules/sync/sync.module";
import { WorkspacesModule } from "./modules/workspaces/workspaces.module";

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true }),
    AuthModule,
    WorkspacesModule,
    SyncModule,
    MediaModule,
    AdminModule,
  ],
  providers: [PrismaService],
})
export class AppModule {}
