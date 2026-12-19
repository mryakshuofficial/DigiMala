import { createParamDecorator, ExecutionContext } from "@nestjs/common";

export type CurrentUser = {
  userId: string;
  sessionId: string;
  platformRole: "USER" | "SUPER_ADMIN";
};

export const CurrentUser = createParamDecorator(
  (_data: unknown, context: ExecutionContext): CurrentUser => {
    const request = context.switchToHttp().getRequest<{ user: CurrentUser }>();
    return request.user;
  },
);
