import "server-only";
import { cache } from "react";
import type {
  CreateCommitParentData,
  UpdateCommitParentData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List commit parents
///////////////////////////////////////////////////////////////////////////
export const listCommitParents = cache(() => {
  return query((client) => client.GET("/commit_parents"));
});

///////////////////////////////////////////////////////////////////////////
// Create commit parent
///////////////////////////////////////////////////////////////////////////
export const createCommitParent = (body: CreateCommitParentData["body"]) => {
  return query((client) =>
    client.POST("/commit_parents", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get commit parent
///////////////////////////////////////////////////////////////////////////
export const getCommitParent = cache((id: string) => {
  return query((client) =>
    client.GET("/commit_parents/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update commit parent
///////////////////////////////////////////////////////////////////////////
export const updateCommitParent = (
  id: string,
  body: UpdateCommitParentData["body"],
) => {
  return query((client) =>
    client.PATCH("/commit_parents/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete commit parent
///////////////////////////////////////////////////////////////////////////
export const deleteCommitParent = (id: string) => {
  return query((client) =>
    client.DELETE("/commit_parents/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
