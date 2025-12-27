import "server-only";
import { cache } from "react";
import type { CreateBranchData, UpdateBranchData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List branches
///////////////////////////////////////////////////////////////////////////
export const listBranches = cache((repositoryId: string) => {
  return query((client) =>
    client.GET("/branches", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create branch
///////////////////////////////////////////////////////////////////////////
export const createBranch = (body: CreateBranchData["body"]) => {
  return query((client) =>
    client.POST("/branches", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get branch
///////////////////////////////////////////////////////////////////////////
export const getBranch = cache((id: string) => {
  return query((client) =>
    client.GET("/branches/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update branch
///////////////////////////////////////////////////////////////////////////
export const updateBranch = (id: string, body: UpdateBranchData["body"]) => {
  return query((client) =>
    client.PATCH("/branches/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete branch
///////////////////////////////////////////////////////////////////////////
export const deleteBranch = (id: string) => {
  return query((client) =>
    client.DELETE("/branches/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
