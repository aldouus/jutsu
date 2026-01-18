import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import { cacheLife, cacheTag } from "next/cache";
import { publicQuery, query } from "@/lib/api/runner";
import { getCachedUser, getCurrentUser } from "@/lib/auth";

interface UserWithAvatar {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
  id?: string;
}

type UserData = UserWithAvatar | null;

function unwrapUserResponse(response: unknown): UserWithAvatar | null {
  if (!response) return null;
  const data = response as { data?: UserWithAvatar } | UserWithAvatar;
  if ("data" in data && data.data) {
    return data.data;
  }
  return data as UserWithAvatar;
}

export async function getCachedUserByUsername(username: string): Promise<{
  data: UserData;
  error: string | null;
}> {
  "use cache";
  cacheLife("hours");
  cacheTag(`user-${username}`);

  const result = await Effect.runPromise(
    publicQuery((client) =>
      client.GET("/users/username/{username}", {
        params: { path: { username } },
      }),
    ).pipe(
      Effect.map((response) => ({
        data: unwrapUserResponse(response),
        error: null,
      })),
      Effect.catchAll((e) => Effect.succeed({ data: null, error: String(e) })),
    ),
  );

  return result;
}

export interface CurrentUserWithAvatar {
  id: string;
  username: string;
  avatarUrl?: string;
}

const fetchUserAvatar = (userId: string) =>
  query((client) =>
    client.GET("/users/{id}", { params: { path: { id: userId } } }),
  ).pipe(
    Effect.map((response) => {
      const data = unwrapUserResponse(response);
      return data?.avatar_urls?.["512"] ?? data?.avatar_urls?.["64"];
    }),
    Effect.catchAll(() => Effect.succeed(undefined)),
  );

/**
 * Get the current authenticated user with their avatar URL.
 * Uses React's cache() for request-level deduplication - multiple calls
 * in the same request will only fetch the data once.
 */
export const getCachedCurrentUserWithAvatar = cache(
  async (): Promise<CurrentUserWithAvatar | null> => {
    // First check the cookie cache
    const cachedUser = await Effect.runPromise(
      getCachedUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
    );

    if (cachedUser) {
      // If we have avatar URL in cache, use it
      if (cachedUser.avatarUrl) {
        return cachedUser;
      }

      // Otherwise fetch the avatar URL
      const avatarUrl = await Effect.runPromise(fetchUserAvatar(cachedUser.id));
      return { ...cachedUser, avatarUrl };
    }

    // Fall back to fetching current user from API
    const user = await Effect.runPromise(
      getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
    );

    if (user?.id && user.username) {
      const avatarUrl = await Effect.runPromise(fetchUserAvatar(user.id));
      return {
        id: user.id,
        username: user.username,
        avatarUrl,
      };
    }

    return null;
  },
);
