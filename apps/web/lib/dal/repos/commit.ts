import "server-only";
import { cache } from "react";
import type { CreateCommitData, UpdateCommitData } from "@/lib/api/generated";
import { query, readQuery } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List commits
///////////////////////////////////////////////////////////////////////////
export const listCommits = cache(
  (
    repositoryId: string,
    bookmarkId?: string,
    opts?: { limit?: number; cursor?: string },
  ) => {
    return readQuery((client) =>
      client.GET("/commits", {
        params: {
          query: {
            repository_id: repositoryId,
            bookmark_id: bookmarkId,
            limit: opts?.limit,
            cursor: opts?.cursor,
          },
        },
      }),
    );
  },
);

///////////////////////////////////////////////////////////////////////////
// Create commit
///////////////////////////////////////////////////////////////////////////
export const createCommit = (body: CreateCommitData["body"]) => {
  return query((client) =>
    client.POST("/commits", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get commit
///////////////////////////////////////////////////////////////////////////
export const getCommit = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/commits/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update commit
///////////////////////////////////////////////////////////////////////////
export const updateCommit = (id: string, body: UpdateCommitData["body"]) => {
  return query((client) =>
    client.PATCH("/commits/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete commit
///////////////////////////////////////////////////////////////////////////
export const deleteCommit = (id: string) => {
  return query((client) =>
    client.DELETE("/commits/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
