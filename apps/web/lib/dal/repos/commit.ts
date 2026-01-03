import "server-only";
import { cache } from "react";
import type { CreateCommitData, UpdateCommitData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List commits
///////////////////////////////////////////////////////////////////////////
export const listCommits = cache((repositoryId: string) => {
  return query((client) =>
    client.GET("/commits", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// List commits for public repository
///////////////////////////////////////////////////////////////////////////
export const listCommitsForPublicRepository = cache((repositoryId: string) => {
  return query((client) =>
    client.GET("/repositories/id/{repository_id}/commits", {
      params: {
        path: { repository_id: repositoryId },
      },
    }),
  );
});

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
  return query((client) =>
    client.GET("/commits/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get commit by change_id for public repository
///////////////////////////////////////////////////////////////////////////
export const getCommitByChangeId = cache(
  (repositoryId: string, changeId: string) => {
    return query((client) =>
      client.GET("/repositories/id/{repository_id}/commits/{change_id}", {
        params: {
          path: { repository_id: repositoryId, change_id: changeId },
        },
      }),
    );
  },
);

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
