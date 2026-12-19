import {
  IsEmail,
  IsIn,
  IsOptional,
  IsString,
  Length,
  MinLength,
} from "class-validator";

export class RegisterDto {
  @IsString()
  @Length(1, 120)
  fullName!: string;

  @IsOptional()
  @IsEmail()
  email?: string;

  @IsOptional()
  @IsString()
  @Length(8, 20)
  mobile?: string;

  @IsString()
  @MinLength(8)
  password!: string;

  @IsString()
  @Length(2, 8)
  preferredLanguage!: string;
}

export class LoginDto {
  @IsString()
  identifier!: string;

  @IsString()
  password!: string;
}

export class OtpRequestDto {
  @IsIn(["email", "mobile"])
  type!: "email" | "mobile";

  @IsString()
  identifier!: string;
}

export class OtpVerifyDto {
  @IsString()
  @Length(6, 6)
  code!: string;
}

export class RefreshDto {
  @IsString()
  refreshToken!: string;
}

export class ForgotPasswordDto {
  @IsString()
  identifier!: string;
}
