import { Effect } from "effect";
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
      return yield* Effect.fail(new TwoFactorRequiredError());
    }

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

    return data;
  });
