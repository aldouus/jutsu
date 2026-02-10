"use server";

import { Effect, Match } from "effect";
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

  return Match.value(result).pipe(
    Match.tag("Success", () => ({ success: true })),
    // Always return success to not reveal whether email exists
    Match.tag("Failure", () => ({ success: true })),
    Match.exhaustive,
  );
}
