import "server-only";
import { cache } from "react";
import type {
  CreatePullRequestAssigneeData,
  UpdatePullRequestAssigneeData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List pull request assignees
///////////////////////////////////////////////////////////////////////////
export const listPullRequestAssignees = cache(() => {
  return query((client) => client.GET("/pull_request_assignees"));
});

///////////////////////////////////////////////////////////////////////////
// Create pull request assignee
///////////////////////////////////////////////////////////////////////////
export const createPullRequestAssignee = (
  body: CreatePullRequestAssigneeData["body"],
) => {
  return query((client) =>
    client.POST("/pull_request_assignees", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get pull request assignee
///////////////////////////////////////////////////////////////////////////
export const getPullRequestAssignee = cache((id: string) => {
  return query((client) =>
    client.GET("/pull_request_assignees/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update pull request assignee
///////////////////////////////////////////////////////////////////////////
export const updatePullRequestAssignee = (
  id: string,
  body: UpdatePullRequestAssigneeData["body"],
) => {
  return query((client) =>
    client.PATCH("/pull_request_assignees/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete pull request assignee
///////////////////////////////////////////////////////////////////////////
export const deletePullRequestAssignee = (id: string) => {
  return query((client) =>
    client.DELETE("/pull_request_assignees/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
