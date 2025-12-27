import "server-only";
import { cache } from "react";
import type {
  CreateIssueAssigneeData,
  UpdateIssueAssigneeData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List issue assignees
///////////////////////////////////////////////////////////////////////////
export const listIssueAssignees = cache(() => {
  return query((client) => client.GET("/issue_assignees"));
});

///////////////////////////////////////////////////////////////////////////
// Create issue assignee
///////////////////////////////////////////////////////////////////////////
export const createIssueAssignee = (body: CreateIssueAssigneeData["body"]) => {
  return query((client) =>
    client.POST("/issue_assignees", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get issue assignee
///////////////////////////////////////////////////////////////////////////
export const getIssueAssignee = cache((id: string) => {
  return query((client) =>
    client.GET("/issue_assignees/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update issue assignee
///////////////////////////////////////////////////////////////////////////
export const updateIssueAssignee = (
  id: string,
  body: UpdateIssueAssigneeData["body"],
) => {
  return query((client) =>
    client.PATCH("/issue_assignees/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete issue assignee
///////////////////////////////////////////////////////////////////////////
export const deleteIssueAssignee = (id: string) => {
  return query((client) =>
    client.DELETE("/issue_assignees/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
