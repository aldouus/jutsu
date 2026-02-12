"use server";

import { Effect, Match } from "effect";
import { revalidatePath, revalidateTag } from "next/cache";
import { getAuthHeaders } from "@/lib/auth/server";
import type { BottomBarDisplayMode } from "@/lib/types/preferences";

interface ActionResult {
  success: boolean;
  error?: string;
}

export async function updateBottomBarDisplayModeAction(
  userId: string,
  mode: BottomBarDisplayMode,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/users/${userId}/preferences`, {
          method: "PATCH",
          headers: {
            "Content-Type": "application/json",
            Authorization: headers.Authorization ?? "",
          },
          body: JSON.stringify({ bottom_bar_display_mode: mode }),
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to update display mode");
      }

      return yield* Effect.tryPromise(() => response.json());
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidateTag("user-preferences", "default");
      revalidatePath("/settings/appearance");
      revalidatePath("/", "layout");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to update display mode",
    })),
    Match.exhaustive,
  );
}
