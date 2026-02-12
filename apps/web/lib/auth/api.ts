import { Effect } from "effect";
import { cookies } from "next/headers";
import type {
  LoginUserResponse,
  RegisterUserData,
  RegisterUserResponse,
} from "@/lib/api/generated";
import {
  InvalidCredentialsError,
  RegistrationError,
  TwoFactorRequiredError,
} from "./errors";
import { getBaseUrl, getJsonHeaders } from "./headers";

const forwardRefreshTokenCookie = (response: Response) =>
  Effect.gen(function* () {
    const setCookieHeader = response.headers.get("set-cookie");
    if (!setCookieHeader) return;

    const refreshTokenMatch = setCookieHeader.match(
      /refresh_token=([^;]+).*?max-age=(\d+)/i,
    );
    if (!refreshTokenMatch?.[1] || !refreshTokenMatch[2]) return;

    const cookieStore = yield* Effect.promise(() => cookies());

    cookieStore.set("refresh_token", refreshTokenMatch[1], {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "lax",
      maxAge: Number.parseInt(refreshTokenMatch[2], 10),
      path: "/",
    });
  });

export const loginApi = (email: string, password: string) =>
  Effect.gen(function* () {
    const response = yield* Effect.tryPromise({
      try: () =>
        fetch(`${getBaseUrl()}/auth/login`, {
          method: "POST",
          headers: getJsonHeaders(),
          body: JSON.stringify({ email, password }),
        }),
      catch: () => new InvalidCredentialsError(),
    });

    if (!response.ok) {
      return yield* Effect.fail(new InvalidCredentialsError());
    }

    const data: LoginUserResponse = yield* Effect.tryPromise({
      try: () => response.json(),
      catch: () => new InvalidCredentialsError(),
    });

    if (data.requires_2fa) {
      return yield* Effect.fail(
        new TwoFactorRequiredError({
          challengeToken: (data as unknown as { challenge_token: string })
            .challenge_token,
        }),
      );
    }

    yield* forwardRefreshTokenCookie(response);

    return data;
  });

export const registerApi = (params: RegisterUserData["body"]) =>
  Effect.gen(function* () {
    const response = yield* Effect.tryPromise({
      try: () =>
        fetch(`${getBaseUrl()}/auth/register`, {
          method: "POST",
          headers: getJsonHeaders(),
          body: JSON.stringify(params),
        }),
      catch: () => new RegistrationError({ code: "network_error" }),
    });

    if (!response.ok) {
      const error = yield* Effect.tryPromise({
        try: () => response.json(),
        catch: () => ({ error: "registration_failed" }),
      });

      return yield* Effect.fail(
        new RegistrationError({ code: error.error || "registration_failed" }),
      );
    }

    const data: RegisterUserResponse = yield* Effect.tryPromise({
      try: () => response.json(),
      catch: () => new RegistrationError({ code: "parse_error" }),
    });

    yield* forwardRefreshTokenCookie(response);

    return data;
  });
