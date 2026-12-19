import { BadRequestException, Injectable } from "@nestjs/common";
import { Prisma } from "@prisma/client";

import { PrismaService } from "../prisma/prisma.service";

@Injectable()
export class SyncService {
  constructor(private readonly prisma: PrismaService) {}

  async initialSnapshot(userId: string) {
    const [user, workspaces, notifications] = await Promise.all([
      this.prisma.user.findUnique({
        where: { id: userId },
        select: {
          id: true,
          fullName: true,
          email: true,
          mobile: true,
          preferredLanguage: true,
        },
      }),
      this.prisma.workspace.findMany({
        where: { members: { some: { userId, status: "ACTIVE" } } },
        include: { members: { where: { userId } } },
      }),
      this.prisma.notification.findMany({
        where: { userId },
        take: 50,
        orderBy: { createdAt: "desc" },
      }),
    ]);
    return { user, workspaces, notifications };
  }

  async acceptOperation(userId: string, body: Record<string, unknown>) {
    const clientOpId = String(body.clientOpId ?? "");
    const operationType = String(body.operationType ?? "");
    if (!clientOpId || !operationType) {
      throw new BadRequestException("invalid_sync_operation");
    }
    return this.prisma.syncOperation.upsert({
      where: { clientOpId },
      create: {
        clientOpId,
        userId,
        workspaceId:
          typeof body.workspaceId === "string" ? body.workspaceId : null,
        operationType,
        payload: body as Prisma.InputJsonValue,
        status: "PENDING",
      },
      update: {},
    });
  }
}
