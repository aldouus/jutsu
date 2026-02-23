import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import { readQuery } from "@/lib/api/runner";
import type {
  Bookmark,
  Change,
  ChangedFile,
  FileStatus,
} from "@/lib/types/change";
import { listBookmarksRaw } from "./bookmark";
import { getCommit, listCommits } from "./commit";
import { listCommitFilesByCommitId } from "./commit-file";

///////////////////////////////////////////////////////////////////////////
// Get change by ID with files
///////////////////////////////////////////////////////////////////////////
export const getChange = cache((_repositoryId: string, changeId: string) => {
  return getCommit(changeId).pipe(
    Effect.flatMap((commitResponse) => {
      const commit =
        commitResponse &&
        typeof commitResponse === "object" &&
        "data" in commitResponse
          ? (commitResponse as { data: typeof commitResponse }).data
          : commitResponse;

      const commitDbId = commit.id ?? changeId;

      return listCommitFilesByCommitId(commitDbId).pipe(
        Effect.map((commitFilesResponse) => {
          const unwrappedFiles =
            commitFilesResponse &&
            typeof commitFilesResponse === "object" &&
            "data" in commitFilesResponse
              ? (commitFilesResponse as { data: unknown }).data
              : commitFilesResponse;

          const commitFilesArray = Array.isArray(unwrappedFiles)
            ? unwrappedFiles
            : [];
          const files: ChangedFile[] = commitFilesArray.map((cf) => ({
            path: cf.path ?? "unknown",
            status: (cf.change_type as FileStatus) ?? "modified",
            additions: cf.lines_added,
            deletions: cf.lines_deleted,
          }));

          const authors: Change["authors"] = [];
          if (commit.author) {
            const avatarUrls = commit.author.avatar_urls as
              | Record<string, string>
              | undefined;
            authors.push({
              id: commit.author.id,
              username: commit.author.username,
              name:
                commit.author.name ??
                ([commit.author.first_name, commit.author.last_name]
                  .filter(Boolean)
                  .join(" ") ||
                  undefined),
              email: commit.author.email ?? "unknown@example.com",
              avatarUrl: avatarUrls?.["64"] ?? avatarUrls?.["512"],
            });
          }

          const change: Change = {
            changeId: changeId,
            commitId: commit.sha ?? changeId,
            description: commit.message ?? "",
            authors,
            timestamp: commit.committed_at ?? new Date().toISOString(),
            files,
          };

          return change;
        }),
      );
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// List changes for a repository
// Note: Currently maps to commits endpoint.
///////////////////////////////////////////////////////////////////////////
export const listChanges = cache(
  (
    repositoryId: string,
    bookmarkId?: string,
    opts?: { limit?: number; cursor?: string },
  ) => {
    return listCommits(repositoryId, bookmarkId, opts).pipe(
      Effect.map((commits) => {
        const unwrapped =
          commits && typeof commits === "object" && "data" in commits
            ? (commits as { data: unknown }).data
            : commits;
        const commitArray = Array.isArray(unwrapped) ? unwrapped : [];
        const changes: Change[] = commitArray.map((commit) => {
          const authors: Change["authors"] = [];
          if (commit.author) {
            const avatarUrls = commit.author.avatar_urls as
              | Record<string, string>
              | undefined;
            authors.push({
              id: commit.author.id,
              username: commit.author.username,
              name:
                commit.author.name ??
                ([commit.author.first_name, commit.author.last_name]
                  .filter(Boolean)
                  .join(" ") ||
                  undefined),
              email: commit.author.email ?? "unknown@example.com",
              avatarUrl: avatarUrls?.["64"] ?? avatarUrls?.["512"],
            });
          }
          return {
            changeId: commit.change_id ?? commit.id ?? "",
            commitId: commit.sha ?? "",
            description: commit.message ?? "",
            authors,
            timestamp: commit.committed_at ?? new Date().toISOString(),
            files: [],
          };
        });

        const nextCursor =
          commits && typeof commits === "object" && "next_cursor" in commits
            ? (commits as { next_cursor?: string }).next_cursor
            : undefined;

        return { changes, nextCursor };
      }),
    );
  },
);

///////////////////////////////////////////////////////////////////////////
// Get bookmarks (branches) for a repository
// Note: Jujutsu uses "bookmarks" instead of "branches"
///////////////////////////////////////////////////////////////////////////
export const listBookmarks = cache((repositoryId: string) => {
  return listBookmarksRaw(repositoryId).pipe(
    Effect.map((bookmarksData) => {
      const unwrapped =
        bookmarksData &&
        typeof bookmarksData === "object" &&
        "data" in bookmarksData
          ? (bookmarksData as { data: unknown }).data
          : bookmarksData;
      const bookmarkArray = Array.isArray(unwrapped) ? unwrapped : [];
      const bookmarks: Bookmark[] = bookmarkArray.map((bookmark) => ({
        id: bookmark.id ?? bookmark.name ?? "",
        name: bookmark.name ?? "",
        headCommitId: bookmark.head_commit_id,
        commitCount: bookmark.commit_count ?? undefined,
      }));

      return bookmarks;
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get diff contents for a change
///////////////////////////////////////////////////////////////////////////
export const getChangeDiff = cache(
  (_repositoryId: string, changeId: string) => {
    return readQuery((client) =>
      client.GET("/commits/{id}/diff", {
        params: { path: { id: changeId } },
      }),
    ).pipe(
      Effect.map((response) => {
        const unwrapped =
          response && typeof response === "object" && "data" in response
            ? (response as { data: typeof response }).data
            : response;

        const diffContents: Record<
          string,
          { oldContent?: string; newContent?: string; status?: string }
        > = {};

        for (const file of unwrapped?.files ?? []) {
          if (file.path) {
            diffContents[file.path] = {
              oldContent: file.old_content ?? undefined,
              newContent: file.new_content ?? undefined,
              status: file.status ?? undefined,
            };
          }
        }

        return diffContents;
      }),
      Effect.catchAll((error) =>
        Effect.gen(function* () {
          yield* Effect.logWarning("Failed to fetch diff contents", {
            changeId,
            error: String(error),
          });
          return {};
        }),
      ),
    );
  },
);

///////////////////////////////////////////////////////////////////////////
// Get changed files for a commit/change
// Note: When backend adds file diff data, update this.
///////////////////////////////////////////////////////////////////////////
export const getChangedFiles = cache(
  (
    _repositoryId: string,
    _changeId: string,
  ): Effect.Effect<ChangedFile[], never, never> => {
    return Effect.succeed([]);
  },
);
