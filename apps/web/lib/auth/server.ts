import "server-only";

import { Effect } from "effect";
import type { GetCurrentUserResponse } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";
import { getAccessToken } from "./cookies";
import { NoSessionError, UnauthorizedError } from "./errors";
import { getCfAccessHeaders } from "./headers";
import { verifyAccessToken } from "./jwt";

export type User = GetCurrentUserResponse;

export const getSession = Effect.gen(function* () {
  const token = yield* getAccessToken;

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

  if (!payload?.jti) {
    return null;
  }

  const user = yield* query((client) => client.GET("/auth/me")).pipe(
    Effect.catchAll((error) =>
      Effect.logWarning("Failed to confirm session with API", { error }).pipe(
        Effect.map(() => null),
      ),
    ),
  );

  if (!user) {
    return null;
  }

  return payload;
});

export const getCurrentUser = Effect.gen(function* () {
  const token = yield* getAccessToken;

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
  const token = yield* getAccessToken;

  const authHeaders: Record<string, string> = {
    "Content-Type": "application/json",
    ...getCfAccessHeaders(),
  };

  if (token) {
    authHeaders.Authorization = `Bearer ${token}`;
  }

  return authHeaders;
});
