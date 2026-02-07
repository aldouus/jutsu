"use server";

import { Effect } from "effect";
import { query } from "@/lib/api/runner";

interface ActionResult {
  success: boolean;
  error?: string;
}

export async function verifyEmailAction(
  token: string,
): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.POST("/auth/email/verify/{token}", {
        params: { path: { token } },
      }),
    ),
  );

  if (result._tag === "Success") {
    return { success: true };
  }

  return { success: false, error: "Invalid or expired verification token" };
}
