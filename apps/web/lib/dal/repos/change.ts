import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import { query } from "@/lib/api/runner";
import type {
  Bookmark,
  Change,
  ChangedFile,
  FileStatus,
} from "@/lib/types/change";
import { listBranches } from "./branch";
import { getCommitByChangeId, listCommitsForPublicRepository } from "./commit";

///////////////////////////////////////////////////////////////////////////
// Get change by ID with files
///////////////////////////////////////////////////////////////////////////
export const getChange = cache((repositoryId: string, changeId: string) => {
  return Effect.all([
    getCommitByChangeId(repositoryId, changeId),
    getChangeDiff(repositoryId, changeId),
  ]).pipe(
    Effect.map(([commit, diffContents]) => {
      const files: ChangedFile[] = Object.entries(diffContents).map(
        ([path, content]) => ({
          path,
          status:
            content.oldContent === undefined
              ? "added"
              : content.newContent === undefined
                ? "deleted"
                : ("modified" as FileStatus),
          additions: undefined,
          deletions: undefined,
        }),
      );

      const change: Change = {
        changeId: commit.change_id ?? changeId,
        commitId: commit.sha ?? changeId,
        description: commit.message ?? "",
        authors: commit.author_id
          ? [
              {
                id: commit.author_id,
                username: "unknown",
                email: "unknown@example.com",
              },
            ]
          : [],
        timestamp: commit.committed_at ?? new Date().toISOString(),
        files,
      };

      return change;
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// List changes for a repository
// Note: Currently maps to commits endpoint.
///////////////////////////////////////////////////////////////////////////
export const listChanges = cache((repositoryId: string) => {
  return listCommitsForPublicRepository(repositoryId).pipe(
    Effect.map((commits) => {
      const changes: Change[] = commits.map((commit) => ({
        changeId: commit.change_id ?? commit.id ?? "",
        commitId: commit.sha ?? "",
        description: commit.message ?? "",
        authors: commit.author_id
          ? [
              {
                id: commit.author_id,
                username: "unknown",
                email: "unknown@example.com",
              },
            ]
          : [],
        timestamp: commit.committed_at ?? new Date().toISOString(),
        files: [],
      }));

      return changes;
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get bookmarks (branches) for a repository
// Note: Jujutsu uses "bookmarks" instead of "branches"
///////////////////////////////////////////////////////////////////////////
export const listBookmarks = cache((repositoryId: string) => {
  return listBranches(repositoryId).pipe(
    Effect.map((branches) => {
      const bookmarks: Bookmark[] = branches.map((branch) => ({
        id: branch.id ?? branch.name ?? "",
        name: branch.name ?? "",
        headCommitId: branch.head_commit_id,
      }));

      return bookmarks;
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get diff contents for a change
///////////////////////////////////////////////////////////////////////////
export const getChangeDiff = cache((repositoryId: string, changeId: string) => {
  return query((client) =>
    client.GET("/repositories/id/{repository_id}/commits/{change_id}/diff", {
      params: { path: { repository_id: repositoryId, change_id: changeId } },
    }),
  ).pipe(
    Effect.map((response) => {
      const diffContents: Record<
        string,
        { oldContent?: string; newContent?: string }
      > = {};

      for (const file of response.files ?? []) {
        if (file.path) {
          diffContents[file.path] = {
            oldContent: file.old_content ?? undefined,
            newContent: file.new_content ?? undefined,
          };
        }
      }

      return diffContents;
    }),
    Effect.catchAll(() => Effect.succeed({})),
  );
});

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
