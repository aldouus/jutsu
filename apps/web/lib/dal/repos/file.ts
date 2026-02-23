import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type { CreateFileData, UpdateFileData } from "@/lib/api/generated";
import { query, readQuery, getReadHeaders } from "@/lib/api/runner";
import { getBaseUrl } from "@/lib/auth/headers";

///////////////////////////////////////////////////////////////////////////
// List files
///////////////////////////////////////////////////////////////////////////
export const listFiles = cache((repositoryId: string, bookmarkId?: string) => {
  return readQuery((client) =>
    client.GET("/files", {
      params: {
        query: {
          repository_id: repositoryId,
          bookmark_id: bookmarkId,
        },
      },
    }),
  ).pipe(
    Effect.map((response) => {
      const unwrapped =
        response && typeof response === "object" && "data" in response
          ? (response as { data: unknown }).data
          : response;
      return Array.isArray(unwrapped) ? unwrapped : [];
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// List tree entries at a path
///////////////////////////////////////////////////////////////////////////
export interface TreeEntry {
  name: string;
  path: string;
  type: "blob" | "tree";
}

export const listTree = cache(
  (repositoryId: string, bookmarkId: string, path?: string) => {
    return readQuery((client) =>
      client.GET("/files/tree", {
        params: {
          query: {
            repository_id: repositoryId,
            bookmark_id: bookmarkId,
            path,
          },
        },
      }),
    ).pipe(
      Effect.map((response) => {
        return (response?.data ?? []) as TreeEntry[];
      }),
    );
  },
);

///////////////////////////////////////////////////////////////////////////
// Get file content (returns text/plain, uses direct fetch)
///////////////////////////////////////////////////////////////////////////
export const getFileContent = cache(
  (repositoryId: string, bookmarkId: string, path: string) => {
    return Effect.gen(function* () {
      const headers = yield* getReadHeaders;
      const url = new URL(`${getBaseUrl()}/files/content`);
      url.searchParams.set("repository_id", repositoryId);
      url.searchParams.set("bookmark_id", bookmarkId);
      url.searchParams.set("path", path);

      const response = yield* Effect.tryPromise(() =>
        fetch(url.toString(), { headers, cache: "no-store" }),
      );

      if (!response.ok) return yield* Effect.fail("fetch failed");
      return yield* Effect.tryPromise(() => response.text());
    });
  },
);

///////////////////////////////////////////////////////////////////////////
// Create file
///////////////////////////////////////////////////////////////////////////
export const createFile = (body: CreateFileData["body"]) => {
  return query((client) =>
    client.POST("/files", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get file
///////////////////////////////////////////////////////////////////////////
export const getFile = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/files/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update file
///////////////////////////////////////////////////////////////////////////
export const updateFile = (id: string, body: UpdateFileData["body"]) => {
  return query((client) =>
    client.PATCH("/files/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete file
///////////////////////////////////////////////////////////////////////////
export const deleteFile = (id: string) => {
  return query((client) =>
    client.DELETE("/files/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
