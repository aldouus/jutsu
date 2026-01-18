"use server";

import { Effect, Match } from "effect";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import {
  getCurrentUser,
  loginApi,
  RegistrationError,
  registerApi,
  setAccessToken,
  setCachedUser,
} from "@/lib/auth";
import type { LoginFormData, RegisterFormData } from "./schemas";

export interface AuthActionState {
  success: boolean;
  error?: string;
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

      if (user) {
        yield* setCachedUser({
          id: user.id as string,
          username: user.username as string,
        });
      }

      return data;
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/", "layout");
      redirect("/");
    }),
    Match.tag("Failure", ({ cause }) => {
      const error = cause._tag === "Fail" ? cause.error : null;

      if (error && typeof error === "object" && "_tag" in error) {
        if (error._tag === "TwoFactorRequiredError") {
          return {
            success: false,
            error: "Two-factor authentication required",
          };
        }

        if (error._tag === "InvalidCredentialsError") {
          return { success: false, error: "Invalid email or password" };
        }
      }

      return { success: false, error: "An unexpected error occurred" };
    }),
    Match.exhaustive,
  );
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

      if (user) {
        yield* setCachedUser({
          id: user.id,
          username: user.username,
          avatarUrl: user.avatar_url ?? undefined,
        });
      }

      return data;
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/", "layout");
      redirect("/");
    }),
    Match.tag("Failure", ({ cause }) => {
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
    }),
    Match.exhaustive,
  );
}
