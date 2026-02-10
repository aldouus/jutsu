"use server";

import { Effect, Match } from "effect";
import { query } from "@/lib/api/runner";

interface ActionResult {
  success: boolean;
  error?: string;
}

export async function verifyEmailAction(token: string): Promise<ActionResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.GET("/auth/email/verify/{token}", {
        params: { path: { token } },
      }),
    ),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => ({ success: true })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Invalid or expired verification token",
    })),
    Match.exhaustive,
  );
}
