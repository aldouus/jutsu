"use server";

import { Effect, Match } from "effect";
import { redirect } from "next/navigation";
import {
  loginApi,
  RegistrationError,
  registerApi,
  setSession,
} from "@/lib/auth";

export interface AuthActionState {
  success: boolean;
  error?: string;
}

export async function loginAction(
  _prevState: AuthActionState,
  formData: FormData,
): Promise<AuthActionState> {
  const email = formData.get("email") as string;
  const password = formData.get("password") as string;

  if (!email || !password) {
    return { success: false, error: "Email and password are required" };
  }

  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const data = yield* loginApi(email, password);

      if (!data.access_token) {
        return yield* Effect.fail({ _tag: "MissingTokenError" as const });
      }

      yield* setSession({
        accessToken: data.access_token,
        refreshToken: data.access_token,
        expiresIn: data.expires_in,
      });

      return data;
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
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
  _prevState: AuthActionState,
  formData: FormData,
): Promise<AuthActionState> {
  const username = formData.get("username") as string;
  const email = formData.get("email") as string;
  const password = formData.get("password") as string;
  const name = formData.get("name") as string | null;

  if (!username || !email || !password) {
    return {
      success: false,
      error: "Username, email, and password are required",
    };
  }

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

      yield* setSession({
        accessToken: data.access_token,
        refreshToken: data.access_token,
        expiresIn: data.expires_in,
      });

      return data;
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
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
