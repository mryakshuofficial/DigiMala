import { ForbiddenException, Injectable } from "@nestjs/common";

import { CurrentUser } from "../auth/current-user.decorator";
import { PrismaService } from "../prisma/prisma.service";

@Injectable()
export class AdminService {
  constructor(private readonly prisma: PrismaService) {}

  async platformOverview(user: CurrentUser) {
    this.requireSuperAdmin(user);
    const [users, workspaces, reports, suspendedWorkspaces] = await Promise.all(
      [
        this.prisma.user.count(),
        this.prisma.workspace.count(),
        this.prisma.communityReport.count({ where: { status: "OPEN" } }),
        this.prisma.workspace.count({ where: { status: "SUSPENDED" } }),
      ],
    );
    return { users, workspaces, reports, suspendedWorkspaces };
  }

  async auditLogs(user: CurrentUser) {
    this.requireSuperAdmin(user);
    return this.prisma.auditLog.findMany({
      take: 100,
      orderBy: { createdAt: "desc" },
    });
  }

  private requireSuperAdmin(user: CurrentUser) {
    if (user.platformRole !== "SUPER_ADMIN") {
      throw new ForbiddenException("platform_admin_only");
    }
  }
}
