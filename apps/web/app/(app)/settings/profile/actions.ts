"use server";

import { Effect, Match } from "effect";
import { revalidatePath, revalidateTag } from "next/cache";
import { cookies } from "next/headers";
import { redirect } from "next/navigation";
import { query } from "@/lib/api/runner";
import {
  clearAccessToken,
  clearCachedUser,
  getCachedUser,
  setCachedUser,
} from "@/lib/auth";
import { getAuthHeaders } from "@/lib/auth/server";
import { logoutUser } from "@/lib/dal/auth";

interface UpdateProfileData {
  first_name?: string;
  last_name?: string;
}

interface ActionResult {
  success: boolean;
  error?: string;
}

interface UploadAvatarResult extends ActionResult {
  avatarUrls?: Record<string, string>;
}

export async function updateProfileAction(
  userId: string,
  data: UpdateProfileData,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.PATCH("/users/{id}", {
        params: { path: { id: userId } },
        body: data,
      }),
    ),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      revalidateTag("api-cache", "default");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to update profile",
    })),
    Match.exhaustive,
  );
}

export async function uploadAvatarAction(
  userId: string,
  formData: FormData,
): Promise<UploadAvatarResult> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/avatar`, {
          method: "POST",
          headers: {
            Authorization: headers.Authorization ?? "",
          },
          body: formData,
        }),
      );

      if (!response.ok) {
        const errorData = yield* Effect.tryPromise(() => response.json()).pipe(
          Effect.catchAll(() => Effect.succeed({} as Record<string, unknown>)),
        );
        const errorMessage =
          typeof errorData.error === "string"
            ? errorData.error
            : typeof errorData.message === "string"
              ? errorData.message
              : `Upload failed: ${response.statusText}`;
        return yield* Effect.fail(errorMessage);
      }

      const responseData = yield* Effect.tryPromise(() => response.json());
      const avatarUrls =
        responseData.data?.avatar_urls ?? responseData.avatar_urls;

      const avatarUrl = avatarUrls?.["512"] ?? avatarUrls?.["64"];
      if (avatarUrl) {
        const cachedUser = yield* getCachedUser.pipe(
          Effect.catchAll(() => Effect.succeed(null)),
        );
        if (cachedUser) {
          yield* setCachedUser({ ...cachedUser, avatarUrl }).pipe(
            Effect.catchAll(() => Effect.succeed(undefined)),
          );
        }
      }

      revalidatePath("/settings/profile");
      revalidateTag("api-cache", "default");

      return avatarUrls as Record<string, string>;
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => ({
      success: true,
      avatarUrls: value,
    })),
    Match.tag("Failure", ({ cause }) => {
      const error =
        cause._tag === "Fail" && typeof cause.error === "string"
          ? cause.error
          : "Upload failed";
      return { success: false, error };
    }),
    Match.exhaustive,
  );
}

export async function deleteAvatarAction(
  userId: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/avatar`, {
          method: "DELETE",
          headers: {
            Authorization: headers.Authorization ?? "",
          },
        }),
      );

      if (!response.ok && response.status !== 204) {
        const errorData = yield* Effect.tryPromise(() => response.json()).pipe(
          Effect.catchAll(() => Effect.succeed({} as Record<string, unknown>)),
        );
        const errorMessage =
          typeof errorData.error === "string"
            ? errorData.error
            : typeof errorData.message === "string"
              ? errorData.message
              : `Delete failed: ${response.statusText}`;
        return yield* Effect.fail(errorMessage);
      }

      const cachedUser = yield* getCachedUser.pipe(
        Effect.catchAll(() => Effect.succeed(null)),
      );
      if (cachedUser) {
        yield* setCachedUser({ ...cachedUser, avatarUrl: undefined }).pipe(
          Effect.catchAll(() => Effect.succeed(undefined)),
        );
      }

      revalidatePath("/settings/profile");
      revalidateTag("api-cache", "default");
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => ({ success: true })),
    Match.tag("Failure", ({ cause }) => {
      const error =
        cause._tag === "Fail" && typeof cause.error === "string"
          ? cause.error
          : "Delete failed";
      return { success: false, error };
    }),
    Match.exhaustive,
  );
}

export async function setup2faAction(): Promise<{
  success: boolean;
  secret?: string;
  provisioningUri?: string;
  backupCodes?: string[];
  error?: string;
}> {
  const result = await Effect.runPromiseExit(
    query((client) => client.POST("/auth/2fa/setup", {})),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => ({
      success: true,
      secret: value.secret,
      provisioningUri: value.provisioning_uri,
      backupCodes: value.backup_codes,
    })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to set up 2FA",
    })),
    Match.exhaustive,
  );
}

export async function enable2faAction(
  code: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    query((client) => client.POST("/auth/2fa/enable", { body: { code } })),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Invalid code. Please try again.",
    })),
    Match.exhaustive,
  );
}

export async function disable2faAction(
  code: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    query((client) => client.POST("/auth/2fa/disable", { body: { code } })),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Invalid code. Please try again.",
    })),
    Match.exhaustive,
  );
}

export async function logoutAction(): Promise<void> {
  await Effect.runPromise(
    logoutUser().pipe(Effect.catchAll(() => Effect.succeed(undefined))),
  );
  const cookieStore = await cookies();
  cookieStore.delete("jutsu-access-token");
  cookieStore.delete("jutsu-user");
  cookieStore.delete("refresh_token");
  redirect("/");
}
