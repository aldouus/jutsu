"use server";

import { Effect } from "effect";
import { revalidatePath } from "next/cache";
import { requireUser } from "@/lib/auth";
import { createRepository } from "@/lib/dal/repos/repository";

export interface CreateRepoActionState {
  success: boolean;
  error?: string;
  repoUrl?: string;
}

export async function createRepoAction(data: {
  name: string;
  description?: string;
  visibility: "public" | "private";
}): Promise<CreateRepoActionState> {
  const result = await Effect.runPromiseExit(
    Effect.gen(function* () {
      const user = yield* requireUser;

      if (!user.username) {
        return yield* Effect.fail({ _tag: "NoUsernameError" as const });
      }

      const url = `${user.username}/${data.name}`;

      const repo = yield* createRepository({
        name: data.name,
        description: data.description,
        visibility: data.visibility,
        url,
      });

      return { repo, username: user.username };
    }),
  );

  if (result._tag === "Success") {
    const { username } = result.value;
    revalidatePath(`/${username}`);
    return {
      success: true,
      repoUrl: `/${username}/${data.name}`,
    };
  }

  const cause = result.cause;
  if (cause._tag === "Fail") {
    const error = cause.error;

    if (error && typeof error === "object" && "_tag" in error) {
      if (error._tag === "NoUsernameError") {
        return { success: false, error: "User profile incomplete" };
      }
      if (error._tag === "ApiError") {
        return { success: false, error: "Failed to create repository" };
      }
    }
  }

  return { success: false, error: "An unexpected error occurred" };
}
