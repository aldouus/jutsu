"use server";

import { Effect, Match } from "effect";
import { revalidatePath } from "next/cache";
import { getBaseUrl } from "@/lib/auth/headers";
import { getAuthHeaders } from "@/lib/auth/server";

interface PasskeyRegistrationOptions {
  challenge: string;
  challenge_id: string;
  rp: { name: string; id: string };
  user: { id: string; name: string; displayName: string };
  pubKeyCredParams: Array<{ type: string; alg: number }>;
  timeout: number;
  attestation: string;
  authenticatorSelection: {
    authenticatorAttachment: string;
    residentKey: string;
    userVerification: string;
  };
  excludeCredentials: Array<{ id: string; type: string }>;
}

interface Passkey {
  id: string;
  name: string | null;
  created_at: string;
  last_used_at: string | null;
}

export async function getRegistrationOptions(): Promise<{
  success: boolean;
  options?: PasskeyRegistrationOptions;
  error?: string;
}> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl = getBaseUrl();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys/register/options`, {
          method: "POST",
          headers,
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to get registration options");
      }

      return yield* Effect.tryPromise(() => response.json());
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => ({
      success: true,
      options: value as PasskeyRegistrationOptions,
    })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to get registration options",
    })),
    Match.exhaustive,
  );
}

export async function verifyRegistration(
  challengeId: string,
  attestationResponse: Record<string, unknown>,
  name?: string,
): Promise<{ success: boolean; passkey?: Passkey; error?: string }> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl = getBaseUrl();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys/register/verify`, {
          method: "POST",
          headers,
          body: JSON.stringify({
            challenge_id: challengeId,
            attestation_response: attestationResponse,
            name,
          }),
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Passkey verification failed");
      }

      return yield* Effect.tryPromise(() => response.json());
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => {
      revalidatePath("/settings/profile");
      return { success: true, passkey: value as Passkey };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Passkey verification failed",
    })),
    Match.exhaustive,
  );
}

export async function listPasskeysAction(): Promise<{
  success: boolean;
  passkeys?: Passkey[];
  error?: string;
}> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl = getBaseUrl();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys`, {
          method: "GET",
          headers,
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to list passkeys");
      }

      const data = yield* Effect.tryPromise(() => response.json());
      return data.passkeys as Passkey[];
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => ({
      success: true,
      passkeys: value,
    })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to list passkeys",
    })),
    Match.exhaustive,
  );
}

export async function renamePasskeyAction(
  id: string,
  name: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl = getBaseUrl();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys/${id}`, {
          method: "PATCH",
          headers,
          body: JSON.stringify({ name }),
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to rename passkey");
      }
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to rename passkey",
    })),
    Match.exhaustive,
  );
}

export async function deletePasskeyAction(
  id: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const headers = yield* getAuthHeaders;
      const apiUrl = getBaseUrl();

      const response = yield* Effect.tryPromise(() =>
        fetch(`${apiUrl}/auth/passkeys/${id}`, {
          method: "DELETE",
          headers,
        }),
      );

      if (!response.ok) {
        return yield* Effect.fail("Failed to delete passkey");
      }
    }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to delete passkey",
    })),
    Match.exhaustive,
  );
}
