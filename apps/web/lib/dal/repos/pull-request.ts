import "server-only";
import { Effect } from "effect";
import { cache } from "react";
import type {
  CreatePullRequestData,
  UpdatePullRequestData,
} from "@/lib/api/generated";
import { query, readQuery } from "@/lib/api/runner";

///////////////////////////////////////////////////////////////////////////
// List pull requests
///////////////////////////////////////////////////////////////////////////
export const listPullRequests = cache((repositoryId: string) => {
  return readQuery((client) =>
    client.GET("/pull_requests", {
      params: {
        query: {
          repository_id: repositoryId,
        },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Create pull request
///////////////////////////////////////////////////////////////////////////
type CreatePullRequestBody = Omit<
  CreatePullRequestData["body"],
  "closed_at" | "merged_at"
> & {
  source_bookmark_id?: string;
  target_bookmark_id?: string;
  author_id?: string;
  closed_at?: string | null;
  merged_at?: string | null;
};

export const createPullRequest = (body: CreatePullRequestBody) => {
  return query((client) =>
    client.POST("/pull_requests", {
      body: body as CreatePullRequestData["body"],
    }),
  ).pipe(
    Effect.map((res) => {
      // Backend wraps response in { data: ... } but OpenAPI spec says it's direct
      const data = res as unknown as { data?: typeof res } | typeof res;
      return "data" in data && data.data ? data.data : res;
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get pull request
///////////////////////////////////////////////////////////////////////////
export const getPullRequest = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/pull_requests/{id}", {
      params: {
        path: { id },
      },
    }),
  );
});

///////////////////////////////////////////////////////////////////////////
// Get pull request by repository and number
///////////////////////////////////////////////////////////////////////////
export const getPullRequestByNumber = cache(
  (repositoryId: string, number: number) => {
    return Effect.gen(function* () {
      const prs = yield* listPullRequests(repositoryId);
      const unwrapped =
        prs && typeof prs === "object" && "data" in prs
          ? (prs as { data: unknown }).data
          : prs;
      const prList = Array.isArray(unwrapped) ? unwrapped : [];
      const pr = prList.find((p) => p.number === number);
      if (!pr) {
        return yield* Effect.fail({ _tag: "NotFound" as const, status: 404 });
      }
      return pr;
    });
  },
);

///////////////////////////////////////////////////////////////////////////
// Update pull request
///////////////////////////////////////////////////////////////////////////
export const updatePullRequest = (
  id: string,
  body: UpdatePullRequestData["body"],
) => {
  return query((client) =>
    client.PATCH("/pull_requests/{id}", {
      params: {
        path: { id },
      },
      body,
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Delete pull request
///////////////////////////////////////////////////////////////////////////
export const deletePullRequest = (id: string) => {
  return query((client) =>
    client.DELETE("/pull_requests/{id}", {
      params: {
        path: { id },
      },
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Merge pull request
///////////////////////////////////////////////////////////////////////////
export type MergeStrategy = "merge" | "rebase" | "squash";

export const mergePullRequest = (
  id: string,
  strategy: MergeStrategy = "rebase",
) => {
  return query((client) =>
    client.POST("/pull_requests/{id}/merge", {
      params: {
        path: { id },
      },
      body: { strategy },
    }),
  );
};

///////////////////////////////////////////////////////////////////////////
// Get pull request commits
///////////////////////////////////////////////////////////////////////////
export const getPullRequestCommits = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/pull_requests/{id}/commits" as "/pull_requests/{id}", {
      params: {
        path: { id },
      },
    }),
  ) as unknown as ReturnType<
    typeof query<{
      data: {
        commits: Array<{
          sha: string;
          message: string;
          author_name: string;
          author_email: string;
          authored_at: string;
        }>;
      };
      error?: unknown;
      response: Response;
    }>
  >;
});

///////////////////////////////////////////////////////////////////////////
// Get pull request files
///////////////////////////////////////////////////////////////////////////
export const getPullRequestFiles = cache((id: string) => {
  return readQuery((client) =>
    client.GET("/pull_requests/{id}/files" as "/pull_requests/{id}", {
      params: {
        path: { id },
      },
    }),
  ) as unknown as ReturnType<
    typeof query<{
      data: {
        files: Array<{
          path: string;
          status: "added" | "modified" | "deleted";
        }>;
      };
      error?: unknown;
      response: Response;
    }>
  >;
});

///////////////////////////////////////////////////////////////////////////
// Get pull request file diff
///////////////////////////////////////////////////////////////////////////
export const getPullRequestFileDiff = cache((id: string, filePath: string) => {
  return readQuery((client) =>
    client.GET("/pull_requests/{id}/diff", {
      params: {
        path: { id },
        query: { path: filePath },
      },
    }),
  ) as unknown as ReturnType<
    typeof query<{
      data: {
        path: string;
        old_content: string;
        new_content: string;
      };
      error?: unknown;
      response: Response;
    }>
  >;
});
