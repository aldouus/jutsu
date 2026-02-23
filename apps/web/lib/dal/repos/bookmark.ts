import "server-only";
import { cache } from "react";
import type {
  CreateBookmarkData,
  UpdateBookmarkData,
} from "@/lib/api/generated";
import { query, readQuery } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List bookmarks
///////////////////////////////////////////////////////////////////////////
export const listBookmarksRaw = cache((repositoryId: string) => {
  return readQuery((client) =>
    client.GET("/bookmarks", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create bookmark
///////////////////////////////////////////////////////////////////////////
export const createBookmark = (body: CreateBookmarkData["body"]) => {
  return query((client) =>
    client.POST("/bookmarks", {
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get bookmark
///////////////////////////////////////////////////////////////////////////
export const getBookmark = cache((id: string) => {
  return query((client) =>
    client.GET("/bookmarks/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Update bookmark
///////////////////////////////////////////////////////////////////////////
export const updateBookmark = (
  id: string,
  body: UpdateBookmarkData["body"],
) => {
  return query((client) =>
    client.PATCH("/bookmarks/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete bookmark
///////////////////////////////////////////////////////////////////////////
export const deleteBookmark = (id: string) => {
  return query((client) =>
    client.DELETE("/bookmarks/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};
