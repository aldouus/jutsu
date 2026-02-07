"use server";

import { Effect } from "effect";
import { query } from "@/lib/api/runner";

interface ActionResult {
  success: boolean;
  error?: string;
}

export async function requestPasswordResetAction(
  email: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/password/reset/request", {
        body: { email },
      }),
    ),
  );

  if (result._tag === "Success") {
    return { success: true };
  }

  // Always return success to not reveal whether email exists
  return { success: true };
}
