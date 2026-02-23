"use server";

import { Effect } from "effect";
import { revalidatePath, revalidateTag } from "next/cache";
import { getUserId } from "@/lib/auth";
import { createPullRequest } from "@/lib/dal/repos/pull-request";
import {
  starRepository,
  unstarRepositoryByRepoId,
} from "@/lib/dal/repos/repository";

interface CreatePullRequestInput {
  title: string;
  description?: string;
  repositoryId: string;
  sourceBookmarkId: string;
  targetBookmarkId: string;
}

interface CreatePullRequestResult {
  id?: string;
  number?: number;
  error?: string;
}

export async function createPullRequestAction(
  input: CreatePullRequestInput,
): Promise<CreatePullRequestResult> {
  const result = await Effect.runPromise(
    Effect.gen(function* () {
      const authorId = yield* getUserId;
      if (!authorId) {
        return {
          id: undefined,
          error: "You must be logged in to create a pull request",
        };
      }

      return yield* createPullRequest({
        title: input.title,
        repository_id: input.repositoryId,
        source_bookmark_id: input.sourceBookmarkId,
        target_bookmark_id: input.targetBookmarkId,
        author_id: authorId,
        status: "open",
      }).pipe(
        Effect.map((pr) => ({
          id: pr.id,
          number: pr.number,
          error: undefined,
        })),
        Effect.catchAll((e) =>
          Effect.succeed({
            id: undefined,
            error: String(e) || "Failed to create pull request",
          }),
        ),
      );
    }),
  );

  if (result.id) {
    revalidatePath(`/[username]/[repo]`, "page");
    revalidateTag("api-cache", "default");
  }

  return result;
}

interface StarResult {
  success: boolean;
  error?: string;
}

export async function starRepositoryAction(
  repositoryId: string,
): Promise<StarResult> {
  const result = await Effect.runPromiseExit(starRepository(repositoryId));

  if (result._tag === "Success") {
    revalidateTag("api-cache", "default");
    return { success: true };
  }

  const error = result.cause._tag === "Fail" ? result.cause.error : null;
  if (error && typeof error === "object" && "body" in error) {
    const body = error.body as { error?: string };
    if (body.error === "already starred") {
      return { success: true };
    }
  }

  return { success: false, error: "Failed to star repository" };
}

export async function unstarRepositoryAction(
  repositoryId: string,
): Promise<StarResult> {
  const result = await Effect.runPromiseExit(
    unstarRepositoryByRepoId(repositoryId),
  );

  if (result._tag === "Success") {
    revalidateTag("api-cache", "default");
    return { success: true };
  }

  const error = result.cause._tag === "Fail" ? result.cause.error : null;
  if (error && typeof error === "object" && "body" in error) {
    const body = error.body as { error?: string };
    if (body.error === "not starred") {
      return { success: true };
    }
  }

  return { success: false, error: "Failed to unstar repository" };
}
