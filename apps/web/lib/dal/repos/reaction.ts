import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import { query } from "@/lib/api/runner";

export interface Reaction {
  id: string;
  emoji: string;
  userId: string;
  reviewCommentId: string;
  user?: {
    id: string;
    username: string;
  };
  insertedAt: string;
}

type ApiReaction = {
  id?: string;
  emoji?: string;
  user_id?: string;
  review_comment_id?: string;
  user?: {
    id?: string;
    username?: string;
  };
  inserted_at?: string;
};

const transformReaction = (r: ApiReaction): Reaction => ({
  id: r.id ?? "",
  emoji: r.emoji ?? "",
  userId: r.user_id ?? "",
  reviewCommentId: r.review_comment_id ?? "",
  user: r.user
    ? {
        id: r.user.id ?? "",
        username: r.user.username ?? "",
      }
    : undefined,
  insertedAt: r.inserted_at ?? "",
});

export const ALLOWED_EMOJIS = [
  "+1",
  "-1",
  "laugh",
  "confused",
  "heart",
  "hooray",
  "rocket",
  "eyes",
] as const;

export type EmojiType = (typeof ALLOWED_EMOJIS)[number];

export const EMOJI_MAP: Record<EmojiType, string> = {
  "+1": "👍",
  "-1": "👎",
  laugh: "😄",
  confused: "😕",
  heart: "❤️",
  hooray: "🎉",
  rocket: "🚀",
  eyes: "👀",
};

///////////////////////////////////////////////////////////////////////////
// List reactions for a comment
///////////////////////////////////////////////////////////////////////////
export const listReactions = cache((reviewCommentId: string) => {
  return query((client) =>
    client.GET("/reactions", {
      params: {
        query: {
          review_comment_id: reviewCommentId,
        },
      },
    }),
  ).pipe(
    Effect.map((result) => ({
      data: ((result as { data?: ApiReaction[] }).data ?? []).map(
        transformReaction,
      ),
    })),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create reaction
///////////////////////////////////////////////////////////////////////////
export const createReaction = (reviewCommentId: string, emoji: EmojiType) => {
  return query((client) =>
    client.POST("/reactions", {
      body: {
        review_comment_id: reviewCommentId,
        emoji,
      },
    }),
  ).pipe(Effect.map((r) => transformReaction(r as ApiReaction)));
};

///////////////////////////////////////////////////////////////////////////
// Toggle reaction
///////////////////////////////////////////////////////////////////////////
export const toggleReaction = (reviewCommentId: string, emoji: EmojiType) => {
  return query((client) =>
    client.POST("/reactions/toggle", {
      body: {
        review_comment_id: reviewCommentId,
        emoji,
      },
    }),
  ).pipe(
    Effect.map((result) => {
      const r = result as { action?: string; reaction?: ApiReaction };
      return {
        action: r.action as "created" | "deleted",
        reaction: r.reaction ? transformReaction(r.reaction) : null,
      };
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete reaction
///////////////////////////////////////////////////////////////////////////
export const deleteReaction = (id: string) => {
  return query((client) =>
    client.DELETE("/reactions/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
