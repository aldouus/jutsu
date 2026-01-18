import { Effect } from "effect";
import { cookies, headers } from "next/headers";

const ACCESS_TOKEN_COOKIE = "jutsu-access-token";
const USER_INFO_COOKIE = "jutsu-user";
const ACCESS_TOKEN_MAX_AGE = 15 * 60; // 15 minutes
const USER_INFO_MAX_AGE = 60 * 60 * 24 * 7; // 7 days

export interface CachedUserInfo {
  id: string;
  username: string;
  avatarUrl?: string;
}

export const getAccessToken = Effect.gen(function* () {
  const headersList = yield* Effect.promise(() => headers());
  const headerToken = headersList.get("x-access-token");
  if (headerToken) {
    return headerToken;
  }

  const cookieStore = yield* Effect.promise(() => cookies());
  return cookieStore.get(ACCESS_TOKEN_COOKIE)?.value ?? null;
});

export const setAccessToken = (token: string) =>
  Effect.gen(function* () {
    const cookieStore = yield* Effect.promise(() => cookies());
    cookieStore.set(ACCESS_TOKEN_COOKIE, token, {
      httpOnly: true,
      secure: process.env.NODE_ENV === "production",
      sameSite: "lax",
      maxAge: ACCESS_TOKEN_MAX_AGE,
      path: "/",
    });
  });

export const clearAccessToken = Effect.gen(function* () {
  const cookieStore = yield* Effect.promise(() => cookies());
  cookieStore.delete(ACCESS_TOKEN_COOKIE);
});

export const getCachedUser = Effect.gen(function* () {
  const cookieStore = yield* Effect.promise(() => cookies());
  const value = cookieStore.get(USER_INFO_COOKIE)?.value;
  if (!value) return null;

  try {
    return JSON.parse(value) as CachedUserInfo;
  } catch {
    return null;
  }
});

export const setCachedUser = (user: CachedUserInfo) =>
  Effect.gen(function* () {
    const cookieStore = yield* Effect.promise(() => cookies());
    cookieStore.set(USER_INFO_COOKIE, JSON.stringify(user), {
      httpOnly: false,
      secure: process.env.NODE_ENV === "production",
      sameSite: "lax",
      maxAge: USER_INFO_MAX_AGE,
      path: "/",
    });
  });

export const clearCachedUser = Effect.gen(function* () {
  const cookieStore = yield* Effect.promise(() => cookies());
  cookieStore.delete(USER_INFO_COOKIE);
});
