import { Body, Controller, Delete, Get, Post, UseGuards } from "@nestjs/common";
import { ApiBearerAuth, ApiTags } from "@nestjs/swagger";

import { CurrentUser } from "./current-user.decorator";
import { AuthService } from "./auth.service";
import { JwtAccessGuard } from "./jwt-access.guard";
import {
  ForgotPasswordDto,
  LoginDto,
  OtpRequestDto,
  OtpVerifyDto,
  RefreshDto,
  RegisterDto,
} from "./auth.dto";

@ApiTags("auth")
@Controller("auth")
export class AuthController {
  constructor(private readonly auth: AuthService) {}

  @Post("register")
  register(@Body() dto: RegisterDto) {
    return this.auth.register(dto);
  }

  @Post("login/email")
  loginEmail(@Body() dto: LoginDto) {
    return this.auth.login(dto);
  }

  @Post("login/mobile")
  loginMobile(@Body() dto: LoginDto) {
    return this.auth.login(dto);
  }

  @Post("otp/send")
  sendOtp(@Body() dto: OtpRequestDto) {
    return this.auth.sendOtp(dto.type);
  }

  @Post("otp/verify")
  verifyOtp(@Body() _dto: OtpVerifyDto) {
    return { verified: false, reason: "provider_not_configured" };
  }

  @Post("refresh")
  refresh(@Body() dto: RefreshDto) {
    return this.auth.refresh(dto.refreshToken);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAccessGuard)
  @Post("logout")
  logout(@CurrentUser() user: CurrentUser) {
    return this.auth.logout(user.sessionId);
  }

  @Post("password/forgot")
  forgotPassword(@Body() dto: ForgotPasswordDto) {
    return this.auth.forgotPassword(dto.identifier);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAccessGuard)
  @Delete("me")
  deleteMe(@CurrentUser() user: CurrentUser) {
    return this.auth.deleteAccount(user.userId);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAccessGuard)
  @Get("me")
  me(@CurrentUser() user: CurrentUser) {
    return this.auth.currentUser(user.userId);
  }
}
