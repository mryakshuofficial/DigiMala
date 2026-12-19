import {
  BadRequestException,
  Injectable,
  UnauthorizedException,
} from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import { JwtService } from "@nestjs/jwt";
import * as argon2 from "argon2";

import { PrismaService } from "../prisma/prisma.service";
import { LoginDto, RegisterDto } from "./auth.dto";

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwt: JwtService,
    private readonly config: ConfigService,
  ) {}

  async register(dto: RegisterDto) {
    if (!dto.email && !dto.mobile) {
      throw new BadRequestException("email_or_mobile_required");
    }
    const passwordHash = await argon2.hash(dto.password);
    const user = await this.prisma.user.create({
      data: {
        email: dto.email?.toLowerCase(),
        mobile: dto.mobile,
        fullName: dto.fullName,
        preferredLanguage: dto.preferredLanguage,
        passwordHash,
      },
    });
    return this.issueSession(user.id);
  }

  async login(dto: LoginDto) {
    const identifier = dto.identifier.toLowerCase();
    const user = await this.prisma.user.findFirst({
      where: { OR: [{ email: identifier }, { mobile: dto.identifier }] },
    });
    if (
      !user?.passwordHash ||
      !(await argon2.verify(user.passwordHash, dto.password))
    ) {
      throw new UnauthorizedException("invalid_credentials");
    }
    if (user.status !== "ACTIVE")
      throw new UnauthorizedException("user_disabled");
    return this.issueSession(user.id);
  }

  async currentUser(userId: string) {
    return this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        fullName: true,
        email: true,
        mobile: true,
        preferredLanguage: true,
        platformRole: true,
        status: true,
      },
    });
  }

  async refresh(refreshToken: string) {
    const payload = await this.jwt.verifyAsync<{
      userId: string;
      sessionId: string;
    }>(refreshToken, {
      secret: this.config.getOrThrow<string>("JWT_REFRESH_SECRET"),
    });
    const session = await this.prisma.userSession.findUnique({
      where: { id: payload.sessionId },
    });
    if (!session || session.revokedAt || session.expiresAt < new Date()) {
      throw new UnauthorizedException("session_expired");
    }
    if (!(await argon2.verify(session.refreshTokenHash, refreshToken))) {
      throw new UnauthorizedException("invalid_refresh");
    }
    return this.issueTokens(payload.userId, payload.sessionId);
  }

  async logout(sessionId: string) {
    await this.prisma.userSession.updateMany({
      where: { id: sessionId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
  }

  async sendOtp(type: "email" | "mobile") {
    if (this.config.get<string>("OTP_MODE") === "development") {
      return { mode: "development", sent: true };
    }
    throw new BadRequestException(`${type}_provider_not_configured`);
  }

  async forgotPassword(identifier: string) {
    if (!identifier.trim()) {
      throw new BadRequestException("identifier_required");
    }
    if (this.config.get<string>("OTP_MODE") === "development") {
      return { mode: "development", accepted: true };
    }
    throw new BadRequestException("password_reset_provider_not_configured");
  }

  async deleteAccount(userId: string) {
    await this.prisma.userSession.updateMany({
      where: { userId, revokedAt: null },
      data: { revokedAt: new Date() },
    });
    await this.prisma.user.update({
      where: { id: userId },
      data: { status: "DELETED" },
    });
    return { deleted: true };
  }

  private async issueSession(userId: string) {
    const expiresAt = new Date();
    expiresAt.setDate(
      expiresAt.getDate() +
        Number(this.config.get<string>("REFRESH_TOKEN_TTL_DAYS", "30")),
    );
    const session = await this.prisma.userSession.create({
      data: {
        userId,
        refreshTokenHash: "pending",
        expiresAt,
      },
    });
    const tokens = await this.issueTokens(userId, session.id);
    await this.prisma.userSession.update({
      where: { id: session.id },
      data: { refreshTokenHash: await argon2.hash(tokens.refreshToken) },
    });
    return tokens;
  }

  private async issueTokens(userId: string, sessionId: string) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { platformRole: true },
    });
    const payload = { userId, sessionId, platformRole: user.platformRole };
    const accessTokenTtl = this.config.get<string>("ACCESS_TOKEN_TTL", "15m");
    const refreshTokenTtl = `${this.config.get<string>("REFRESH_TOKEN_TTL_DAYS", "30")}d`;
    return {
      accessToken: await this.jwt.signAsync(payload, {
        secret: this.config.getOrThrow<string>("JWT_ACCESS_SECRET"),
        expiresIn: accessTokenTtl as never,
      }),
      refreshToken: await this.jwt.signAsync(payload, {
        secret: this.config.getOrThrow<string>("JWT_REFRESH_SECRET"),
        expiresIn: refreshTokenTtl as never,
      }),
      user: await this.currentUser(userId),
    };
  }
}
