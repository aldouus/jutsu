"use server";

import { Effect, Match } from "effect";
import { revalidatePath } from "next/cache";
import { query } from "@/lib/api/runner";

interface VerifyResult {
  success: boolean;
  error?: string;
}

export async function verifyAdditionalEmailAction(
  token: string,
): Promise<VerifyResult> {
  const result = await Effect.runPromiseExit(
    query((client) =>
      client.GET("/auth/emails/verify/{token}", {
        params: { path: { token } },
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
      error: "Invalid or expired verification token",
    })),
    Match.exhaustive,
  );
}
