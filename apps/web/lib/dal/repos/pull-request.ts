import "server-only";
import { cache } from "react";
import type {
  CreatePullRequestData,
  UpdatePullRequestData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List pull requests
///////////////////////////////////////////////////////////////////////////
export const listPullRequests = cache((repositoryId: string) => {
  return query((client) =>
    client.GET("/pull_requests", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create pull request
///////////////////////////////////////////////////////////////////////////
export const createPullRequest = (body: CreatePullRequestData["body"]) => {
  return query((client) =>
    client.POST("/pull_requests", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get pull request
///////////////////////////////////////////////////////////////////////////
export const getPullRequest = cache((id: string) => {
  return query((client) =>
    client.GET("/pull_requests/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update pull request
///////////////////////////////////////////////////////////////////////////
export const updatePullRequest = (
  id: string,
  body: UpdatePullRequestData["body"],
) => {
  return query((client) =>
    client.PATCH("/pull_requests/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete pull request
///////////////////////////////////////////////////////////////////////////
export const deletePullRequest = (id: string) => {
  return query((client) =>
    client.DELETE("/pull_requests/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
