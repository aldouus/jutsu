"use server";

import { Effect, Match } from "effect";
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

  return Match.value(result).pipe(
    Match.tag("Success", () => ({ success: true })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Invalid or expired token",
    })),
    Match.exhaustive,
  );
}
