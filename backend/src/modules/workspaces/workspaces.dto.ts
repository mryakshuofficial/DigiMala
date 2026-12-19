import { IsIn, IsOptional, IsString, Length } from "class-validator";

export class CreateWorkspaceDto {
  @IsString()
  @Length(1, 120)
  name!: string;

  @IsString()
  @Length(1, 40)
  type!: string;

  @IsOptional()
  settingsJson?: Record<string, unknown>;
}

export class ChangeRoleDto {
  @IsIn(["OWNER", "ADMIN", "MODERATOR", "MEMBER"])
  role!: "OWNER" | "ADMIN" | "MODERATOR" | "MEMBER";
}

export class InviteMemberDto {
  @IsString()
  identifier!: string;

  @IsIn(["email", "mobile", "username"])
  identifierType!: "email" | "mobile" | "username";

  @IsIn(["ADMIN", "MODERATOR", "MEMBER"])
  role!: "ADMIN" | "MODERATOR" | "MEMBER";
}
