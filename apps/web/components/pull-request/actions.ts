"use server";

import { Effect } from "effect";
import { revalidatePath } from "next/cache";
import {
  type MergeStrategy,
  mergePullRequest,
} from "@/lib/dal/repos/pull-request";
import {
  type EmojiType,
  listReactions,
  type Reaction,
  toggleReaction,
} from "@/lib/dal/repos/reaction";
import {
  createReviewComment,
  deleteReviewComment,
  updateReviewComment,
} from "@/lib/dal/repos/review-comment";
import type {
  CreateReviewCommentInput,
  DeleteReviewCommentInput,
  ReviewComment,
  UpdateReviewCommentInput,
} from "@/lib/types/pull-request";

export interface MergePullRequestContext {
  username: string;
  repo: string;
  prNumber: number;
}

export async function mergePullRequestAction(
  pullRequestId: string,
  strategy: MergeStrategy,
  context?: MergePullRequestContext,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    mergePullRequest(pullRequestId, strategy).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchTag("ApiError", (e) =>
        Effect.succeed({
          success: false as const,
          error: e.message || "Failed to merge pull request",
        }),
      ),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  if (result.success && context) {
    revalidatePath(
      `/${context.username}/${context.repo}/pulls/${context.prNumber}`,
      "page",
    );
    revalidatePath(`/${context.username}/${context.repo}/pulls`, "page");
  }

  return result;
}

export async function createReviewCommentAction(
  input: CreateReviewCommentInput,
): Promise<{ success: boolean; comment?: ReviewComment; error?: string }> {
  const result = await Effect.runPromise(
    createReviewComment({
      pull_request_id: input.pull_request_id,
      file_path: input.file_path,
      line_number: input.end_line,
      body: input.body,
    }).pipe(
      Effect.map((comment) => ({
        success: true as const,
        comment: {
          ...comment,
          startLine: input.start_line,
          endLine: input.end_line,
          side: input.side,
        },
      })),
      Effect.catchTag("ApiError", (e) =>
        Effect.succeed({
          success: false as const,
          error: e.message || "Failed to create comment",
        }),
      ),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  return result;
}

export async function updateReviewCommentAction(
  input: UpdateReviewCommentInput,
): Promise<{ success: boolean; comment?: ReviewComment; error?: string }> {
  const result = await Effect.runPromise(
    updateReviewComment(input.comment_id, { body: input.body }).pipe(
      Effect.map((comment) => ({ success: true as const, comment })),
      Effect.catchTag("ApiError", (e) =>
        Effect.succeed({
          success: false as const,
          error: e.message || "Failed to update comment",
        }),
      ),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  return result;
}

export async function deleteReviewCommentAction(
  input: DeleteReviewCommentInput,
): Promise<{ success: boolean; error?: string }> {
  const result = await Effect.runPromise(
    deleteReviewComment(input.comment_id).pipe(
      Effect.map(() => ({ success: true as const })),
      Effect.catchTag("ApiError", (e) =>
        Effect.succeed({
          success: false as const,
          error: e.message || "Failed to delete comment",
        }),
      ),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  return result;
}

export async function listReactionsAction(
  reviewCommentId: string,
): Promise<{ success: boolean; reactions?: Reaction[]; error?: string }> {
  const result = await Effect.runPromise(
    listReactions(reviewCommentId).pipe(
      Effect.map((r) => ({
        success: true as const,
        reactions: r.data,
      })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  return result;
}

export async function toggleReactionAction(
  reviewCommentId: string,
  emoji: EmojiType,
): Promise<{
  success: boolean;
  action?: "created" | "deleted";
  error?: string;
}> {
  const result = await Effect.runPromise(
    toggleReaction(reviewCommentId, emoji).pipe(
      Effect.map((r) => ({
        success: true as const,
        action: r.action,
      })),
      Effect.catchAll((e) =>
        Effect.succeed({
          success: false as const,
          error: String(e),
        }),
      ),
    ),
  );

  return result;
}
