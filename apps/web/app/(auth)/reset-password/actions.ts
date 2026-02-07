"use server";

import { Effect } from "effect";
import { query } from "@/lib/api/runner";

interface ActionResult {
  success: boolean;
  error?: string;
}

export async function resetPasswordAction(
  token: string,
  password: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/password/reset", {
        body: { token, password },
      }),
    ),
  );

  if (result._tag === "Success") {
    return { success: true };
  }

  return { success: false, error: "Invalid or expired token" };
}
