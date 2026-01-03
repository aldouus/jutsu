import "server-only";
import { cache } from "react";
import type {
  CreateRepositoryData,
  UpdateRepositoryData,
} from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List repositories
///////////////////////////////////////////////////////////////////////////
export const listRepositories = cache(() => {
  return query((client) => client.GET("/repositories"));
});

///////////////////////////////////////////////////////////////////////////
// Create repository
///////////////////////////////////////////////////////////////////////////
export const createRepository = (body: CreateRepositoryData["body"]) => {
  return query((client) =>
    client.POST("/repositories", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get repository
///////////////////////////////////////////////////////////////////////////
export const getRepository = cache((id: string) => {
  return query((client) =>
    client.GET("/repositories/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get repository by username + slug
///////////////////////////////////////////////////////////////////////////
export const getRepositoryBySlug = cache((owner: string, name: string) => {
  return query((client) =>
    client.GET("/repositories/{owner}/{name}", {
      params: {
        path: { owner: owner, name: name },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// List public repositories by owner
///////////////////////////////////////////////////////////////////////////
export const listPublicRepositoriesByOwner = cache((owner: string) => {
  return query((client) =>
    client.GET("/users/{owner}/repositories", {
      params: {
        path: { owner },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update repository
///////////////////////////////////////////////////////////////////////////
export const updateRepository = (
  id: string,
  body: UpdateRepositoryData["body"],
) => {
  return query((client) =>
    client.PATCH("/repositories/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete repository
///////////////////////////////////////////////////////////////////////////
export const deleteRepository = (id: string) => {
  return query((client) =>
    client.DELETE("/repositories/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
