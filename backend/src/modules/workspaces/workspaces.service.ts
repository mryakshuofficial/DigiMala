import {
  ForbiddenException,
  Injectable,
  NotFoundException,
} from "@nestjs/common";
import { randomInt } from "crypto";
import { Prisma } from "@prisma/client";

import { PrismaService } from "../prisma/prisma.service";
import {
  ChangeRoleDto,
  CreateWorkspaceDto,
  InviteMemberDto,
} from "./workspaces.dto";

type Permission =
  "manageMembers" | "changeRoles" | "manageSettings" | "viewReports";
type WorkspaceRole = "OWNER" | "ADMIN" | "MODERATOR" | "MEMBER";

const rolePermissions: Record<WorkspaceRole, Permission[]> = {
  OWNER: ["manageMembers", "changeRoles", "manageSettings", "viewReports"],
  ADMIN: ["manageMembers", "changeRoles", "viewReports"],
  MODERATOR: ["viewReports"],
  MEMBER: [],
};

@Injectable()
export class WorkspacesService {
  constructor(private readonly prisma: PrismaService) {}

  async create(userId: string, dto: CreateWorkspaceDto) {
    const code = await this.generateUniqueJoinCode();
    return this.prisma.workspace.create({
      data: {
        code,
        name: dto.name,
        type: dto.type,
        ownerId: userId,
        settingsJson: (dto.settingsJson ?? {}) as Prisma.InputJsonValue,
        members: {
          create: {
            userId,
            role: "OWNER",
            status: "ACTIVE",
          },
        },
      },
    });
  }

  async myWorkspaces(userId: string) {
    return this.prisma.workspace.findMany({
      where: {
        status: "ACTIVE",
        members: { some: { userId, status: "ACTIVE" } },
      },
      include: { members: { where: { userId } } },
      orderBy: { updatedAt: "desc" },
    });
  }

  async joinByCode(userId: string, code: string) {
    const workspace = await this.prisma.workspace.findUnique({
      where: { code },
    });
    if (!workspace || workspace.status !== "ACTIVE") {
      throw new NotFoundException("workspace_unavailable");
    }
    return this.prisma.workspaceJoinRequest.create({
      data: { workspaceId: workspace.id, userId, status: "PENDING" },
    });
  }

  async regenerateCode(userId: string, workspaceId: string) {
    await this.requirePermission(userId, workspaceId, "manageSettings");
    const code = await this.generateUniqueJoinCode();
    const workspace = await this.prisma.workspace.update({
      where: { id: workspaceId },
      data: { code },
    });
    await this.audit(
      userId,
      workspaceId,
      "JOIN_CODE_REGENERATE",
      "Workspace",
      workspaceId,
    );
    return workspace;
  }

  async members(userId: string, workspaceId: string) {
    await this.requireMembership(userId, workspaceId);
    return this.prisma.workspaceMember.findMany({
      where: { workspaceId },
      include: {
        user: {
          select: { id: true, fullName: true, email: true, mobile: true },
        },
      },
      orderBy: { joinedAt: "desc" },
    });
  }

  async changeRole(
    userId: string,
    workspaceId: string,
    memberId: string,
    dto: ChangeRoleDto,
  ) {
    await this.requirePermission(userId, workspaceId, "changeRoles");
    if (dto.role === "OWNER")
      throw new ForbiddenException("owner_transfer_not_supported");
    const member = await this.prisma.workspaceMember.findUniqueOrThrow({
      where: { id: memberId },
    });
    if (member.role === "OWNER")
      throw new ForbiddenException("owner_protected");
    const updated = await this.prisma.workspaceMember.update({
      where: { id: memberId },
      data: { role: dto.role },
    });
    await this.audit(
      userId,
      workspaceId,
      "ROLE_CHANGE",
      "WorkspaceMember",
      memberId,
      { role: dto.role },
    );
    return updated;
  }

  async suspend(userId: string, workspaceId: string, memberId: string) {
    await this.requirePermission(userId, workspaceId, "manageMembers");
    const member = await this.prisma.workspaceMember.findUniqueOrThrow({
      where: { id: memberId },
    });
    if (member.role === "OWNER")
      throw new ForbiddenException("owner_protected");
    const updated = await this.prisma.workspaceMember.update({
      where: { id: memberId },
      data: { status: "SUSPENDED", suspendedAt: new Date() },
    });
    await this.audit(
      userId,
      workspaceId,
      "MEMBER_SUSPEND",
      "WorkspaceMember",
      memberId,
    );
    return updated;
  }

  async invite(userId: string, workspaceId: string, dto: InviteMemberDto) {
    await this.requirePermission(userId, workspaceId, "manageMembers");
    return this.prisma.workspaceInvitation.create({
      data: {
        workspaceId,
        identifier: dto.identifier,
        identifierType: dto.identifierType,
        role: dto.role,
        invitedById: userId,
      },
    });
  }

  async requirePermission(
    userId: string,
    workspaceId: string,
    permission: Permission,
  ) {
    const membership = await this.requireMembership(userId, workspaceId);
    const role = membership.role as WorkspaceRole;
    if (!rolePermissions[role].includes(permission)) {
      throw new ForbiddenException("not_allowed");
    }
    return membership;
  }

  async requireMembership(userId: string, workspaceId: string) {
    const membership = await this.prisma.workspaceMember.findUnique({
      where: { workspaceId_userId: { workspaceId, userId } },
    });
    if (!membership || membership.status !== "ACTIVE") {
      throw new ForbiddenException("not_a_member");
    }
    return membership;
  }

  private async generateUniqueJoinCode() {
    for (let attempt = 0; attempt < 12; attempt += 1) {
      const code = Array.from({ length: 16 }, () => randomInt(0, 10)).join("");
      const exists = await this.prisma.workspace.findUnique({
        where: { code },
      });
      if (!exists) return code;
    }
    throw new Error("join_code_generation_failed");
  }

  private audit(
    actorId: string,
    workspaceId: string,
    action: "ROLE_CHANGE" | "MEMBER_SUSPEND" | "JOIN_CODE_REGENERATE",
    targetType: string,
    targetId: string,
    metadata: Record<string, unknown> = {},
  ) {
    return this.prisma.auditLog.create({
      data: {
        actorId,
        workspaceId,
        action,
        targetType,
        targetId,
        metadata: metadata as Prisma.InputJsonValue,
      },
    });
  }
}
