import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type {
  CreateRepositoryCollaboratorData,
  UpdateRepositoryCollaboratorData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List repository collaborators
///////////////////////////////////////////////////////////////////////////
export const listRepositoryCollaborators = cache((repositoryId: string) => {
  return query((client) =>
    client.GET("/repository_collaborators", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create repository collaborator
///////////////////////////////////////////////////////////////////////////
export const createRepositoryCollaborator = (
  body: CreateRepositoryCollaboratorData["body"],
) => {
  return query((client) =>
    client.POST("/repository_collaborators", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get repository collaborator
///////////////////////////////////////////////////////////////////////////
export const getRepositoryCollaborator = cache((id: string) => {
  return query((client) =>
    client.GET("/repository_collaborators/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update repository collaborator
///////////////////////////////////////////////////////////////////////////
export const updateRepositoryCollaborator = (
  id: string,
  body: UpdateRepositoryCollaboratorData["body"],
) => {
  return query((client) =>
    client.PATCH("/repository_collaborators/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete repository collaborator
///////////////////////////////////////////////////////////////////////////
export const deleteRepositoryCollaborator = (id: string) => {
  return query((client) =>
    client.DELETE("/repository_collaborators/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};

