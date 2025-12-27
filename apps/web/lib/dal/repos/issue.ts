import "server-only";
import { cache } from "react";
import type { CreateIssueData, UpdateIssueData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List issues
///////////////////////////////////////////////////////////////////////////
export const listIssues = cache((repositoryId: string) => {
  return query((client) =>
    client.GET("/issues", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create issue
///////////////////////////////////////////////////////////////////////////
export const createIssue = (body: CreateIssueData["body"]) => {
  return query((client) =>
    client.POST("/issues", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get issue
///////////////////////////////////////////////////////////////////////////
export const getIssue = cache((id: string) => {
  return query((client) =>
    client.GET("/issues/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update issue
///////////////////////////////////////////////////////////////////////////
export const updateIssue = (id: string, body: UpdateIssueData["body"]) => {
  return query((client) =>
    client.PATCH("/issues/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete issue
///////////////////////////////////////////////////////////////////////////
export const deleteIssue = (id: string) => {
  return query((client) =>
    client.DELETE("/issues/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
