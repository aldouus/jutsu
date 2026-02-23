import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type {
  CreateReviewCommentData,
  UpdateReviewCommentData,
} from "@/lib/api/generated";
import { query, readQuery } from "@/lib/api/runner";
import type { ReviewComment } from "@/lib/types/pull-request";

type ApiComment = {
  id?: string;
  pull_request_id?: string;
  author_id?: string;
  file_path?: string;
  line_number?: number;
  body?: string;
  inserted_at?: string;
  updated_at?: string;
  change_id?: string;
  commit_sha?: string;
  review_id?: string;
  viewer_permissions?: {
    can_edit?: boolean;
    can_delete?: boolean;
  };
};

const transformComment = (c: ApiComment): ReviewComment => ({
  id: c.id ?? "",
  pullRequestId: c.pull_request_id ?? "",
  authorId: c.author_id ?? "",
  filePath: c.file_path ?? "",
  startLine: c.line_number ?? 0,
  endLine: c.line_number ?? 0,
  side: "additions",
  body: c.body ?? "",
  insertedAt: c.inserted_at ?? "",
  updatedAt: c.updated_at ?? "",
  viewerPermissions: c.viewer_permissions
    ? {
        canEdit: c.viewer_permissions.can_edit ?? false,
        canDelete: c.viewer_permissions.can_delete ?? false,
      }
    : undefined,
});

///////////////////////////////////////////////////////////////////////////
// List review comments
///////////////////////////////////////////////////////////////////////////
export const listReviewComments = cache((pullRequestId: string) => {
  return readQuery((client) =>
    client.GET("/review_comments", {
      params: {
        query: {
          pull_request_id: pullRequestId,
        },
      },
    }),
  ).pipe(
    Effect.map((result) => ({
      data: (result.entries ?? []).map(transformComment),
    })),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create review comment
///////////////////////////////////////////////////////////////////////////
export const createReviewComment = (body: CreateReviewCommentData["body"]) => {
  return query((client) =>
    client.POST("/review_comments", {
      body,
    }),
  ).pipe(Effect.map(transformComment));
};

///////////////////////////////////////////////////////////////////////////
// Get review comment
///////////////////////////////////////////////////////////////////////////
export const getReviewComment = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/review_comments/{id}", {
      params: {
        path: { id },
      },
    }),
  ).pipe(Effect.map(transformComment));
});

///////////////////////////////////////////////////////////////////////////
// Update review comment
///////////////////////////////////////////////////////////////////////////
export const updateReviewComment = (
  id: string,
  body: UpdateReviewCommentData["body"],
) => {
  return query((client) =>
    client.PATCH("/review_comments/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  ).pipe(Effect.map(transformComment));
};

///////////////////////////////////////////////////////////////////////////
// Delete review comment
///////////////////////////////////////////////////////////////////////////
export const deleteReviewComment = (id: string) => {
  return query((client) =>
    client.DELETE("/review_comments/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
