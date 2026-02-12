"use server";

import { Effect, Match } from "effect";
import { revalidatePath } from "next/cache";
import { ApiError } from "@/lib/api/client";
import { createSSHKey, deleteSSHKey, listSSHKeys } from "@/lib/dal/auth";

interface SSHKey {
  id: string;
  name: string | null;
  key_type: string;
  fingerprint_sha256: string;
  created_at: string;
  last_used_at: string | null;
}

export async function listSSHKeysAction(): Promise<{
  success: boolean;
  sshKeys?: SSHKey[];
  error?: string;
}> {
  const result = await Effect.runPromiseExit(listSSHKeys());

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => ({
      success: true,
      sshKeys: (value.ssh_keys ?? []) as SSHKey[],
    })),
    Match.tag("Failure", () => ({
      success: false,
      error: "Failed to list SSH keys",
    })),
    Match.exhaustive,
  );
}

export async function createSSHKeyAction(
  publicKey: string,
  name?: string,
): Promise<{
  success: boolean;
  sshKey?: SSHKey;
  error?: string;
  validationErrors?: Record<string, string[]>;
}> {
  const result = await Effect.runPromiseExit(
    createSSHKey({ public_key: publicKey, name: name || undefined }),
  );

  return Match.value(result).pipe(
    Match.tag("Success", ({ value }) => {
      revalidatePath("/settings/profile");
      return { success: true, sshKey: value as SSHKey };
    }),
    Match.tag("Failure", ({ cause }) => {
      if (cause._tag === "Fail" && cause.error instanceof ApiError) {
        if (cause.error.status === 422) {
          const body = cause.error.body as {
            errors?: Record<string, string[]>;
          } | null;
          if (body?.errors) {
            return {
              success: false,
              error: "Validation failed",
              validationErrors: body.errors,
            };
          }
        }
      }
      return { success: false, error: "Failed to add SSH key" };
    }),
    Match.exhaustive,
  );
}

export async function deleteSSHKeyAction(
  id: string,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromiseExit(deleteSSHKey(id));

  return Match.value(result).pipe(
    Match.tag("Success", () => {
      revalidatePath("/settings/profile");
      return { success: true };
    }),
    Match.tag("Failure", ({ cause }) => {
      if (
        cause._tag === "Fail" &&
        cause.error instanceof ApiError &&
        cause.error.status === 404
      ) {
        return { success: false, error: "SSH key not found" };
      }
      return { success: false, error: "Failed to delete SSH key" };
    }),
    Match.exhaustive,
  );
}
