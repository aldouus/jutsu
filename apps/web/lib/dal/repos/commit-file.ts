import "server-only";

import { cache } from "react";
import type {
  CreateCommitFileData,
  UpdateCommitFileData,
} from "@/lib/api/generated";
import { query, readQuery } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List commit files
///////////////////////////////////////////////////////////////////////////
export const listCommitFiles = cache(() => {
  return readQuery((client) => client.GET("/commit_files"));
});

///////////////////////////////////////////////////////////////////////////
// List commit files by commit ID
///////////////////////////////////////////////////////////////////////////
export const listCommitFilesByCommitId = cache((commitId: string) => {
  return readQuery((client) =>
    client.GET("/commit_files", {
      params: {
        query: { commit_id: commitId },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create commit file
///////////////////////////////////////////////////////////////////////////
export const createCommitFile = (body: CreateCommitFileData["body"]) => {
  return query((client) =>
    client.POST("/commit_files", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get commit file
///////////////////////////////////////////////////////////////////////////
export const getCommitFile = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/commit_files/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update commit file
///////////////////////////////////////////////////////////////////////////
export const updateCommitFile = (
  id: string,
  body: UpdateCommitFileData["body"],
) => {
  return query((client) =>
    client.PATCH("/commit_files/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete commit file
///////////////////////////////////////////////////////////////////////////
export const deleteCommitFile = (id: string) => {
  return query((client) =>
    client.DELETE("/commit_files/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
