import { Effect } from "effect";
import { getIronSession } from "iron-session";
import { cookies } from "next/headers";
import { SessionError } from "./errors";
import { BUFFER_TIME_MS, type SessionData, sessionOptions } from "./session";

export const getSession = Effect.tryPromise({
  try: async () => getIronSession<SessionData>(await cookies(), sessionOptions),
  catch: (error) =>
    new SessionError({
      message: error instanceof Error ? error.message : "Failed to get session",
    }),
});

export interface SetSessionOptions {
  accessToken: string;
  refreshToken: string;
  expiresIn?: number;
}

export const setSession = ({
  accessToken,
  refreshToken,
  expiresIn = 900,
}: SetSessionOptions) =>
  Effect.gen(function* () {
    const session = yield* getSession;

    session.accessToken = accessToken;
    session.refreshToken = refreshToken;
    session.tokenExpiry = Date.now() + expiresIn * 1000;

    yield* Effect.tryPromise({
      try: () => session.save(),
      catch: (error) =>
        new SessionError({
          message:
            error instanceof Error ? error.message : "Failed to save session",
        }),
    });
  });

export const clearSession = Effect.gen(function* () {
  const session = yield* getSession;
  session.destroy();
});

export const getAccessToken = Effect.gen(function* () {
  const session = yield* getSession;
  return session.accessToken;
});

export const getRefreshToken = Effect.gen(function* () {
  const session = yield* getSession;
  return session.refreshToken;
});

export const getTokenExpiry = Effect.gen(function* () {
  const session = yield* getSession;
  return session.tokenExpiry;
});

export const isTokenExpiringSoon = Effect.gen(function* () {
  const tokenExpiry = yield* getTokenExpiry;
  if (!tokenExpiry) return true;
  return Date.now() > tokenExpiry - BUFFER_TIME_MS;
});
