"use server";

import { Effect } from "effect";
import { revalidatePath, revalidateTag } from "next/cache";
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

  if (result._tag === "Success") {
    revalidatePath("/settings/profile");
    revalidateTag("api-cache", "default");
    return { success: true };
  }

  return { success: false, error: "Failed to update profile" };
}

export async function uploadAvatarAction(
  userId: string,
  formData: FormData,
): Promise<UploadAvatarResult> {
  try {
    const headers = await Effect.runPromise(getAuthHeaders);
    const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

    const response = await fetch(`${apiUrl}/users/${userId}/avatar`, {
      method: "POST",
      headers: {
        Authorization: headers.Authorization ?? "",
      },
      body: formData,
    });

    if (!response.ok) {
      const errorData = await response.json().catch(() => ({}));
      const errorMessage =
        typeof errorData.error === "string"
          ? errorData.error
          : typeof errorData.message === "string"
            ? errorData.message
            : `Upload failed: ${response.statusText}`;
      return {
        success: false,
        error: errorMessage,
      };
    }

    const responseData = await response.json();
    // Handle backend response that may be wrapped in "data"
    const avatarUrls = responseData.data?.avatar_urls ?? responseData.avatar_urls;

    // Update cached user with new avatar URL
    const avatarUrl = avatarUrls?.["512"] ?? avatarUrls?.["64"];
    if (avatarUrl) {
      const cachedUser = await Effect.runPromise(
        getCachedUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
      );
      if (cachedUser) {
        await Effect.runPromise(
          setCachedUser({ ...cachedUser, avatarUrl }).pipe(
            Effect.catchAll(() => Effect.succeed(undefined)),
          ),
        );
      }
    }

    revalidatePath("/settings/profile");
    revalidateTag("api-cache", "default");

    return {
      success: true,
      avatarUrls,
    };
  } catch (error) {
    return {
      success: false,
      error: error instanceof Error ? error.message : "Upload failed",
    };
  }
}

export async function deleteAvatarAction(
  userId: string,
): Promise<ActionResult> {
  try {
    const headers = await Effect.runPromise(getAuthHeaders);
    const apiUrl = process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

    const response = await fetch(`${apiUrl}/users/${userId}/avatar`, {
      method: "DELETE",
      headers: {
        Authorization: headers.Authorization ?? "",
      },
    });

    if (!response.ok && response.status !== 204) {
      const errorData = await response.json().catch(() => ({}));
      const errorMessage =
        typeof errorData.error === "string"
          ? errorData.error
          : typeof errorData.message === "string"
            ? errorData.message
            : `Delete failed: ${response.statusText}`;
      return {
        success: false,
        error: errorMessage,
      };
    }

    // Update cached user to remove avatar URL
    const cachedUser = await Effect.runPromise(
      getCachedUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
    );
    if (cachedUser) {
      await Effect.runPromise(
        setCachedUser({ ...cachedUser, avatarUrl: undefined }).pipe(
          Effect.catchAll(() => Effect.succeed(undefined)),
        ),
      );
    }

    revalidatePath("/settings/profile");
    revalidateTag("api-cache", "default");

    return { success: true };
  } catch (error) {
    return {
      success: false,
      error: error instanceof Error ? error.message : "Delete failed",
    };
  }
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

  if (result._tag === "Success") {
    const data = result.value;
    return {
      success: true,
      secret: data.secret,
      provisioningUri: data.provisioning_uri,
      backupCodes: data.backup_codes,
    };
  }

  return { success: false, error: "Failed to set up 2FA" };
}

export async function enable2faAction(
  code: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/2fa/enable", { body: { code } }),
    ),
  );

  if (result._tag === "Success") {
    revalidatePath("/settings/profile");
    return { success: true };
  }

  return { success: false, error: "Invalid code. Please try again." };
}

export async function disable2faAction(
  code: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/2fa/disable", { body: { code } }),
    ),
  );

  if (result._tag === "Success") {
    revalidatePath("/settings/profile");
    return { success: true };
  }

  return { success: false, error: "Invalid code. Please try again." };
}

export async function logoutAction(): Promise<void> {
  await Effect.runPromise(
    logoutUser().pipe(Effect.catchAll(() => Effect.succeed(undefined))),
  );
  await Effect.runPromise(clearAccessToken);
  await Effect.runPromise(clearCachedUser);
  redirect("/");
}
