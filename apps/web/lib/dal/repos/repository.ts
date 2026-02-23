import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type {
  CreateRepositoryData,
  UpdateRepositoryData,
} from "@/lib/api/generated";
import { query, readQuery } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List repositories
///////////////////////////////////////////////////////////////////////////
export const listRepositories = cache(() => {
  return readQuery((client) => client.GET("/repositories"));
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
  return readQuery((client) =>
    client.GET("/repositories/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get repository by username + slug
// The public endpoint only returns public repos, so on 404 we fall back
// to the authenticated list endpoint and filter by URL.
///////////////////////////////////////////////////////////////////////////
export const getRepositoryBySlug = cache((owner: string, name: string) => {
  const slug = `${owner}/${name}`;

  return readQuery((client) =>
    client.GET("/repositories/{owner}/{name}", {
      params: {
        path: { owner, name },
      },
    }),
  ).pipe(
    Effect.map((response) => {
      const unwrapped =
        response && typeof response === "object" && "data" in response
          ? (response as { data: typeof response }).data
          : response;
      return unwrapped;
    }),
    Effect.catchTag("ApiError", (e) => {
      if (e.status !== 404) return Effect.fail(e);

      return readQuery((client) => client.GET("/repositories")).pipe(
        Effect.flatMap((response) => {
          const repos = response?.data ?? [];
          const match = repos.find((r: { url?: string }) => r.url === slug);
          if (!match) return Effect.fail(e);
          return Effect.succeed(match);
        }),
      );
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

///////////////////////////////////////////////////////////////////////////
// List repositories by owner (returns private repos if user has access)
// Note: API doesn't support owner filter - filtering done client-side
///////////////////////////////////////////////////////////////////////////
export const listRepositoriesByOwner = cache((owner: string) => {
  return readQuery((client) => client.GET("/repositories")).pipe(
    Effect.map((response) => {
      const repos = response.data ?? [];
      return repos.filter((repo) => repo.url?.startsWith(`${owner}/`));
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Star repository
///////////////////////////////////////////////////////////////////////////
export const starRepository = (repository_id: string) => {
  return query((client) =>
    client.POST("/repository_stars", {
      body: {
        repository_id,
      },
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Unstar repository (by star ID - deprecated, use unstarRepositoryByRepoId)
///////////////////////////////////////////////////////////////////////////
export const unstarRepository = (id: string) => {
  return query((client) =>
    client.DELETE("/repository_stars/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Unstar repository by repository ID (preferred)
///////////////////////////////////////////////////////////////////////////
export const unstarRepositoryByRepoId = (repositoryId: string) => {
  return query((client) =>
    client.DELETE("/repository_stars/repo/{repository_id}", {
      params: {
        path: { repository_id: repositoryId },
      },
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// List my starred repositories
///////////////////////////////////////////////////////////////////////////
export const listMyStarredRepositories = cache(() => {
  return query((client) =>
    client.GET("/repository_stars/me", {
      params: {
        query: { limit: 100 },
      },
    }),
  );
});
