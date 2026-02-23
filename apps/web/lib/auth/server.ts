import "server-only";

import { Effect } from "effect";
import { cookies } from "next/headers";
import { cache } from "react";
import type { GetCurrentUserResponse } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";
import { getAccessToken, setAccessToken } from "./cookies";
import { NoSessionError, UnauthorizedError } from "./errors";
import { getBaseUrl, getCfAccessHeaders } from "./headers";
import { verifyAccessToken } from "./jwt";

export type User = GetCurrentUserResponse;

const refreshAccessToken = Effect.gen(function* () {
  const cookieStore = yield* Effect.promise(() => cookies());
  const refreshToken = cookieStore.get("refresh_token")?.value;

  if (!refreshToken) {
    return yield* Effect.fail(new NoSessionError());
  }

  const apiUrl = getBaseUrl();
  const response = yield* Effect.tryPromise({
    try: () =>
      fetch(`${apiUrl}/auth/refresh`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Cookie: `refresh_token=${refreshToken}`,
          ...getCfAccessHeaders(),
        },
      }),
    catch: () => new NoSessionError(),
  });

  if (!response.ok) {
    return yield* Effect.fail(new NoSessionError());
  }

  const data = yield* Effect.tryPromise({
    try: () =>
      response.json() as Promise<{
        access_token: string;
        refresh_token?: string;
      }>,
    catch: () => new NoSessionError(),
  });

  yield* setAccessToken(data.access_token).pipe(
    Effect.catchAllCause((cause) =>
      Effect.logWarning("Failed to persist refreshed access token", {
        cause: String(cause),
      }),
    ),
  );

  return data.access_token;
});

const resolveValidAccessToken = cache(() =>
  Effect.runPromise(
    Effect.gen(function* () {
      const token = yield* getAccessToken;

      if (!token) {
        return yield* refreshAccessToken.pipe(
          Effect.catchAllCause((cause) =>
            Effect.logDebug("Token refresh skipped (no session)", {
              cause: String(cause),
            }).pipe(Effect.map(() => null as string | null)),
          ),
        );
      }

      const verified = yield* verifyAccessToken(token).pipe(
        Effect.map(() => true),
        Effect.catchAllCause(() => Effect.succeed(false)),
      );

      if (verified) {
        return token;
      }

      return yield* refreshAccessToken.pipe(
        Effect.catchAllCause((cause) =>
          Effect.logWarning("Token refresh failed after verification failure", {
            cause: String(cause),
          }).pipe(Effect.map(() => null as string | null)),
        ),
      );
    }).pipe(
      Effect.catchAllCause((cause) =>
        Effect.logWarning("Unexpected error resolving access token", {
          cause: String(cause),
        }).pipe(Effect.map(() => null as string | null)),
      ),
    ),
  ),
);

const getValidAccessToken = Effect.promise(() => resolveValidAccessToken());

export const getSession = Effect.gen(function* () {
  const token = yield* getValidAccessToken;

  if (!token) {
    return null;
  }

  const payload = yield* verifyAccessToken(token).pipe(
    Effect.catchAll((error) =>
      Effect.logWarning("Failed to verify access token", { error }).pipe(
        Effect.map(() => null),
      ),
    ),
  );

  return payload;
});

export const getCurrentUser = Effect.gen(function* () {
  const token = yield* getValidAccessToken;

  if (!token) {
    return null;
  }

  const user = yield* query((client) => client.GET("/auth/me")).pipe(
    Effect.catchAll((error) =>
      Effect.logWarning("Failed to fetch current user", { error }).pipe(
        Effect.map(() => null),
      ),
    ),
  );

  return user;
});

export const getUserId = Effect.gen(function* () {
  const session = yield* getSession;
  return session?.sub ?? null;
});

export const requireSession = Effect.gen(function* () {
  const session = yield* getSession;

  if (!session) {
    return yield* Effect.fail(new NoSessionError());
  }

  return session;
});

export const requireUser = Effect.gen(function* () {
  const user = yield* getCurrentUser;

  if (!user) {
    return yield* Effect.fail(
      new UnauthorizedError({ message: "User not found" }),
    );
  }

  return user;
});

export const getAuthHeaders = Effect.gen(function* () {
  const token = yield* getValidAccessToken;

  const authHeaders: Record<string, string> = {
    "Content-Type": "application/json",
    ...getCfAccessHeaders(),
  };

  if (token) {
    authHeaders.Authorization = `Bearer ${token}`;
  }

  return authHeaders;
});
