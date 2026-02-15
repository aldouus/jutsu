"use server";

import { Effect, Match } from "effect";
import { revalidatePath } from "next/cache";
import { redirect } from "next/navigation";
import { query } from "@/lib/api/runner";
import { getCurrentUser, setAccessToken, setCachedUser } from "@/lib/auth";
import { setRefreshToken } from "@/lib/auth/api";
import { getBaseUrl, getJsonHeaders } from "@/lib/auth/headers";

interface AuthenticationOptions {
  challenge: string;
  challenge_id: string;
  timeout: number;
  rpId: string;
  userVerification: string;
  allowCredentials: Array<{
    id: string;
    type: string;
    transports?: string[];
  }>;
}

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

export async function getAuthenticationOptions(email?: string): Promise<{
  success: boolean;
  options?: AuthenticationOptions;
  error?: string;
}> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const apiUrl = getBaseUrl();
      const headers = getJsonHeaders();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys/authenticate/options`, {
          method: "POST",
          headers,
          body: JSON.stringify(email ? { email } : {}),
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to get authentication options");
      }

      return yield* Effect.tryPromise(() => response.json());
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => ({
      success: true,
      options: value as AuthenticationOptions,
    })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to get authentication options",
    })),
    Match.exhaustive,
  );
}

export async function verifyAuthentication(
  challengeId: string,
  assertionResponse: Record<string, unknown>,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const apiUrl = getBaseUrl();
      const headers = getJsonHeaders();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys/authenticate/verify`, {
          method: "POST",
          headers,
          body: JSON.stringify({
            challenge_id: challengeId,
            assertion_response: assertionResponse,
          }),
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Passkey authentication failed");
      }

      const data = yield* Effect.tryPromise(() => response.json());

      if (!data.access_token) {
        return yield* Effect.fail("Authentication failed");
      }

      yield* setAccessToken(data.access_token);
      if (data.refresh_token) {
        yield* setRefreshToken(data.refresh_token);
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

  return { success: false, error: "Passkey authentication failed" };
}
