"use server";

import { Cause, Effect, Match } from "effect";
import { revalidatePath, revalidateTag } from "next/cache";
import { cookies } from "next/headers";
import { ApiError } from "@/lib/api/client";
import { query } from "@/lib/api/runner";
import { getCachedUser, setAccessToken, setCachedUser } from "@/lib/auth";
import { getAuthHeaders } from "@/lib/auth/server";
import { logoutUser } from "@/lib/dal/auth";

interface UpdateProfileData {
  first_name?: string;
  last_name?: string;
  username?: string;
}

interface ActionResult {
  success: boolean;
  error?: string;
}

function extractChangesetError(
  cause: Cause.Cause<unknown>,
  field?: string,
): string | null {
  const error = Cause.failureOption(cause).pipe((opt) =>
    opt._tag === "Some" ? opt.value : null,
  );
  if (!(error instanceof ApiError) || !error.body) return null;

  const body = error.body as { errors?: Record<string, string[]> };
  if (!body.errors) return null;

  if (field && body.errors[field]?.[0]) {
    const label = field.charAt(0).toUpperCase() + field.slice(1);
    return `${label} ${body.errors[field][0]}`;
  }

  const firstField = Object.keys(body.errors)[0];
  if (firstField && body.errors[firstField]?.[0]) {
    return body.errors[firstField][0];
  }

  return null;
}

interface UploadAvatarResult extends ActionResult {
  avatarUrls?: Record<string, string>;
}

export async function updateProfileAction(
  userId: string,
  data: UpdateProfileData,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      yield* query((client) =>
        client.PATCH("/users/{id}", {
          params: { path: { id: userId } },
          body: data,
        }),
      );

      if (data.username) {
        const cachedUser = yield* getCachedUser.pipe(
          Effect.catchAll(() => Effect.succeed(null)),
        );
        if (cachedUser) {
          yield* setCachedUser({ ...cachedUser, username: data.username }).pipe(
            Effect.catchAll(() => Effect.succeed(undefined)),
          );
        }
      }
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      revalidateTag("api-cache", "default");
      return { success: true };
    }),
    Match.tag("Failure", ({ cause }) => ({
      success: false,
      error:
        extractChangesetError(cause, "username") ?? "Failed to update profile",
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
        process.env.API_URL ||
        process.env.NEXT_PUBLIC_API_URL ||
        "http://jutsu.local/api";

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
        process.env.API_URL ||
        process.env.NEXT_PUBLIC_API_URL ||
        "http://jutsu.local/api";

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

  if (result._tag === "Success") {
    const tokens = result.value as { access_token?: string };
    if (tokens.access_token) {
      await Effect.runPromise(setAccessToken(tokens.access_token));
    }
    revalidatePath("/settings/profile");
    return { success: true };
  }

  return { success: false, error: "Invalid code. Please try again." };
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

export async function updateShowPrivateContributionsAction(
  userId: string,
  showPrivate: boolean,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.API_URL ||
        process.env.NEXT_PUBLIC_API_URL ||
        "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/preferences`, {
          method: "PATCH",
          headers: {
            "Content-Type": "application/json",
            Authorization: headers.Authorization ?? "",
          },
          body: JSON.stringify({ show_private_contributions: showPrivate }),
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to update preference");
      }

      return yield* Effect.tryPromise(() => response.json());
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to update contribution visibility",
    })),
    Match.exhaustive,
  );
}

export async function addEmailAction(email: string): Promise<
  ActionResult & {
    email?: {
      id: string;
      email: string;
      verified: boolean;
      is_primary: boolean;
      created_at: string;
    };
  }
> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/emails", {
        body: { email } as never,
      }),
    ),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => {
      revalidatePath("/settings/profile");
      return {
        success: true,
        email: value as {
          id: string;
          email: string;
          verified: boolean;
          is_primary: boolean;
          created_at: string;
        },
      };
    }),
    Match.tag("Failure", ({ cause }) => ({
      success: false,
      error: extractChangesetError(cause, "email") ?? "Failed to add email",
    })),
    Match.exhaustive,
  );
}

export async function deleteEmailAction(id: string): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.DELETE("/auth/emails/{id}", {
        params: { path: { id } },
      }),
    ),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to delete email",
    })),
    Match.exhaustive,
  );
}

export async function resendEmailVerificationAction(
  id: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/emails/{id}/resend", {
        params: { path: { id } },
      }),
    ),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => ({ success: true })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to resend verification email",
    })),
    Match.exhaustive,
  );
}

export async function setPrimaryEmailAction(id: string): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.PATCH("/auth/emails/{id}/primary", {
        params: { path: { id } },
      }),
    ),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to set primary email",
    })),
    Match.exhaustive,
  );
}

export async function logoutAction(): Promise<{
  success: boolean;
  error?: string;
}> {
  const result = await Effect.runPromiseExit(logoutUser());

  if (result._tag === "Success") {
    const cookieStore = await cookies();
    cookieStore.delete("jutsu-access-token");
    cookieStore.delete("jutsu-user");
    cookieStore.delete("refresh_token");
    return { success: true };
  }

  return { success: false, error: "Logout failed. Please try again." };
}
