import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type { CreateFileData, UpdateFileData } from "@/lib/api/generated";
import { query } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List files
///////////////////////////////////////////////////////////////////////////
export const listFiles = cache((repositoryId: string, bookmarkId?: string) => {
  return query((client) =>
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
// List tree entries at a path (uses direct fetch — not yet in OpenAPI spec)
///////////////////////////////////////////////////////////////////////////
export interface TreeEntry {
  name: string;
  path: string;
  type: "blob" | "tree";
}

export const listTree = cache(
  (repositoryId: string, bookmarkId: string, path?: string) => {
    return Effect.gen(function* () {
      const { getAuthHeaders } = yield* Effect.promise(
        () => import("@/lib/auth/server"),
      );
      const headers = yield* getAuthHeaders;
      const apiUrl =
        process.env.API_URL || process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";
      const url = new URL(`${apiUrl}/files/tree`);
      url.searchParams.set("repository_id", repositoryId);
      url.searchParams.set("bookmark_id", bookmarkId);
      if (path) url.searchParams.set("path", path);

      const response = yield* Effect.tryPromise(() =>
        fetch(url.toString(), {
          headers: { Authorization: headers.Authorization ?? "" },
          cache: "no-store",
        }),
      );

      if (!response.ok) return [] as TreeEntry[];

      const json = yield* Effect.tryPromise(() => response.json());
      const data = json?.data;
      return Array.isArray(data) ? (data as TreeEntry[]) : ([] as TreeEntry[]);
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
  return query((client) =>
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
