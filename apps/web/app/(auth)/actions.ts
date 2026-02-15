"use server";

import { Effect } from "effect";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { query } from "@/lib/api/runner";
import {
  getCurrentUser,
  loginApi,
  RegistrationError,
  registerApi,
  setAccessToken,
  setCachedUser,
} from "@/lib/auth";
import { setRefreshToken } from "@/lib/auth/api";
import type { LoginFormData, RegisterFormData } from "./schemas";

interface UserWithAvatar {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
  id?: string;
}

function unwrapUserResponse(response: unknown): UserWithAvatar | null {
  if (!response) return null;
  const data = response as { data?: UserWithAvatar } | UserWithAvatar;
  if ("data" in data && data.data) {
    return data.data;
  }
  return data as UserWithAvatar;
}

const fetchUserWithAvatar = (userId: string) =>
  query((client) =>
    client.GET("/users/{id}", { params: { path: { id: userId } } }),
  ).pipe(
    Effect.map(unwrapUserResponse),
    Effect.catchAll(() => Effect.succeed(null)),
  );

export interface AuthActionState {
  success: boolean;
  error?: string;
  challengeToken?: string;
}

export async function loginAction(
  data: LoginFormData,
): Promise<AuthActionState> {
  const { email, password } = data;

  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const data = yield* loginApi(email, password);

      if (!data.access_token) {
        return yield* Effect.fail({ _tag: "MissingTokenError" as const });
      }

      yield* setAccessToken(data.access_token);

      const user = yield* getCurrentUser.pipe(
        Effect.catchAll(() => Effect.succeed(null)),
      );

      if (user?.id && user.username) {
        const fullUser = yield* fetchUserWithAvatar(user.id);
        const avatarUrl =
          fullUser?.avatar_urls?.["512"] ?? fullUser?.avatar_urls?.["64"];

        yield* setCachedUser({
          id: user.id,
          username: user.username,
          avatarUrl,
        });
      }

      return data;
    }),
  );

  if (result._tag === "Success") {
    revalidatePath("/", "layout");
    redirect("/");
  }

  const cause = result.cause;
  const error = cause._tag === "Fail" ? cause.error : null;

  if (error && typeof error === "object" && "_tag" in error) {
    if (error._tag === "TwoFactorRequiredError") {
      return {
        success: false,
        error: "Two-factor authentication required",
        challengeToken: (error as { challengeToken: string }).challengeToken,
      };
    }

    if (error._tag === "InvalidCredentialsError") {
      return { success: false, error: "Invalid email or password" };
    }
  }

  return { success: false, error: "An unexpected error occurred" };
}

export async function registerAction(
  data: RegisterFormData,
): Promise<AuthActionState> {
  const { username, email, password, name } = data;

  const nameParts = name?.trim().split(/\s+/) ?? [];
  const firstName = nameParts[0] ?? username;
  const lastName = nameParts.slice(1).join(" ") || username;

  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const data = yield* registerApi({
        username,
        email,
        password,
        first_name: firstName,
        last_name: lastName,
      });

      if (!data.access_token) {
        return yield* Effect.fail(
          new RegistrationError({ code: "missing_token" }),
        );
      }

      yield* setAccessToken(data.access_token);

      const user = yield* getCurrentUser.pipe(
        Effect.catchAll(() => Effect.succeed(null)),
      );

      if (user?.id && user.username) {
        const fullUser = yield* fetchUserWithAvatar(user.id);
        const avatarUrl =
          fullUser?.avatar_urls?.["512"] ?? fullUser?.avatar_urls?.["64"];

        yield* setCachedUser({
          id: user.id,
          username: user.username,
          avatarUrl,
        });
      }

      return data;
    }),
  );

  if (result._tag === "Success") {
    revalidatePath("/", "layout");
    redirect("/");
  }

  const cause = result.cause;
  const error = cause._tag === "Fail" ? cause.error : null;

  if (error instanceof RegistrationError) {
    const errorMessages: Record<string, string> = {
      email_exists: "An account with this email already exists",
      username_exists: "This username is already taken",
      invalid_email: "Please enter a valid email address",
      weak_password: "Password is too weak",
      network_error: "Network error. Please try again",
      missing_token: "Registration failed. Please try again",
    };

    return {
      success: false,
      error: errorMessages[error.code] || "Registration failed",
    };
  }

  return { success: false, error: "An unexpected error occurred" };
}

interface Verify2faInput {
  challengeToken: string;
  code?: string;
  backupCode?: string;
}

export async function verify2faAction(
  input: Verify2faInput,
): Promise<AuthActionState> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const body: Record<string, string> = {
        challenge_token: input.challengeToken,
      };
      if (input.code) body.code = input.code;
      if (input.backupCode) body.backup_code = input.backupCode;

      // eslint-disable-next-line @typescript-eslint/no-explicit-any
      const data = yield* query((client) =>
        client.POST("/auth/2fa/verify", { body: body as any }),
      );

      if (!data.access_token) {
        return yield* Effect.fail({ _tag: "MissingTokenError" as const });
      }

      yield* setAccessToken(data.access_token);
      const twoFaRefreshToken = (data as Record<string, unknown>).refresh_token;
      if (typeof twoFaRefreshToken === "string") {
        yield* setRefreshToken(twoFaRefreshToken);
      }

      const user = yield* getCurrentUser.pipe(
        Effect.catchAll(() => Effect.succeed(null)),
      );

      if (user?.id && user.username) {
        const fullUser = yield* fetchUserWithAvatar(user.id);
        const avatarUrl =
          fullUser?.avatar_urls?.["512"] ?? fullUser?.avatar_urls?.["64"];

        yield* setCachedUser({
          id: user.id,
          username: user.username,
          avatarUrl,
        });
      }

      return data;
    }),
  );

  if (result._tag === "Success") {
    revalidatePath("/", "layout");
    redirect("/");
  }

  return { success: false, error: "Invalid authentication code" };
}
