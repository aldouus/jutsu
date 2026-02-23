import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { PullRequestFilesClient } from "@/components/pull-request/pull-request-files-client";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { query } from "@/lib/api/runner";
import { getCurrentUser } from "@/lib/auth";
import { resolveRepositoryBySlug } from "@/lib/dal/cached";
import {
  getPullRequestByNumber,
  getPullRequestCommits,
  getPullRequestFileDiff,
  getPullRequestFiles,
} from "@/lib/dal/repos/pull-request";
import { listReviewComments } from "@/lib/dal/repos/review-comment";
import type { FileStatus } from "@/lib/types/change";

interface UserWithAvatar {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
  id?: string;
}

function unwrapUserResponse(response: unknown): UserWithAvatar | null {
  if (!response) return null;
  const data = response as { data?: UserWithAvatar } | UserWithAvatar;
  if ("data" in data && data.data) {
    return data.data;
  }
  return data as UserWithAvatar;
}

const fetchUserWithAvatar = (userId: string) =>
  query((client) =>
    client.GET("/users/{id}", { params: { path: { id: userId } } }),
  ).pipe(
    Effect.map(unwrapUserResponse),
    Effect.catchAll(() => Effect.succeed(null)),
  );

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    prNumber: string;
    path: string[];
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, prNumber, path } = await params;
  const filePath = path.join("/");

  return {
    title: `${filePath} - PR #${prNumber} - ${username}/${repo}`,
    description: `View ${filePath} in pull request #${prNumber}`,
  };
}

async function PullRequestFilesContent({ params }: PageProps) {
  await connection();
  const { username, repo, prNumber, path: pathParts } = await params;
  const prNum = Number.parseInt(prNumber, 10);
  const selectedFilePath = pathParts.join("/");

  if (Number.isNaN(prNum)) {
    notFound();
  }

  const { data: repository, error: repoError } = await resolveRepositoryBySlug(
    username,
    repo,
  );

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const pullRequest = await Effect.runPromise(
    getPullRequestByNumber(repository.id, prNum).pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );

  if (!pullRequest) {
    notFound();
  }

  const prId = pullRequest.id ?? "";

  let rateLimitError: RateLimitError | null = null;

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  const [commitsResult, filesResult, commentsResult] = await Effect.runPromise(
    Effect.all(
      [
        getPullRequestCommits(prId).pipe(
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({
              commits: [] as Array<{
                sha: string;
                message: string;
                author_name: string;
                author_email: string;
                authored_at: string;
              }>,
            });
          }),
        ),
        getPullRequestFiles(prId).pipe(
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({
              files: [] as Array<{
                path: string;
                status: "added" | "modified" | "deleted";
              }>,
            });
          }),
        ),
        listReviewComments(prId).pipe(
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({
              data: [] as Array<
                import("@/lib/types/pull-request").ReviewComment
              >,
            });
          }),
        ),
      ] as const,
      { concurrency: "unbounded" },
    ),
  );

  const files = filesResult.files.map((f) => ({
    path: f.path,
    status: f.status as FileStatus,
  }));

  const selectedFile = files.find((f) => f.path === selectedFilePath);
  if (!selectedFile) {
    notFound();
  }

  const diffEntries = await Effect.runPromise(
    Effect.forEach(
      files,
      (file) =>
        getPullRequestFileDiff(prId, file.path).pipe(
          Effect.map((diff) => ({
            path: file.path,
            oldContent: diff.old_content,
            newContent: diff.new_content,
          })),
          Effect.catchAll(() =>
            Effect.succeed({
              path: file.path,
              oldContent: "",
              newContent: "",
            }),
          ),
        ),
      { concurrency: "unbounded" },
    ),
  );
  const diffContents: Record<
    string,
    { oldContent?: string; newContent?: string }
  > = {};
  for (const entry of diffEntries) {
    diffContents[entry.path] = {
      oldContent: entry.oldContent,
      newContent: entry.newContent,
    };
  }

  const ownerUser = await Effect.runPromise(
    fetchUserWithAvatar(repository.owner_user_id ?? "").pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );
  const ownerAvatarUrl =
    ownerUser?.avatar_urls?.["512"] ?? ownerUser?.avatar_urls?.["64"];

  const userAvatarData = user?.id
    ? await Effect.runPromise(
        fetchUserWithAvatar(user.id).pipe(
          Effect.catchAll(() => Effect.succeed(null)),
        ),
      )
    : null;
  const userAvatarUrl =
    userAvatarData?.avatar_urls?.["512"] ?? userAvatarData?.avatar_urls?.["64"];

  const owner = {
    username,
    avatarUrl: ownerAvatarUrl,
  };

  const userData = user
    ? {
        id: user.id ?? "",
        username: user.username ?? "",
        avatarUrl: userAvatarUrl,
      }
    : null;

  const canMerge = pullRequest.viewer_permissions?.can_merge ?? false;

  const commits = commitsResult.commits.map((c) => ({
    sha: c.sha,
    message: c.message,
    authorName: c.author_name,
    authorEmail: c.author_email,
    authoredAt: c.authored_at,
  }));

  const comments = commentsResult.data ?? [];

  return (
    <>
      <RateLimitToast error={rateLimitError} />
      <PullRequestFilesClient
        owner={owner}
        repoName={repo}
        pullRequest={{
          id: prId,
          number: pullRequest.number,
          title: pullRequest.title ?? "",
          status:
            (pullRequest.status as "open" | "closed" | "merged") ?? "open",
          authorId: pullRequest.author_id ?? "",
          repositoryId: pullRequest.repository_id ?? "",
          sourceBookmarkId: pullRequest.source_bookmark_id ?? "",
          targetBookmarkId: pullRequest.target_bookmark_id ?? "",
          mergedAt: pullRequest.merged_at ?? undefined,
          mergedBy: pullRequest.merged_by ?? undefined,
          closedAt: pullRequest.closed_at ?? undefined,
          insertedAt: pullRequest.inserted_at ?? "",
          updatedAt: pullRequest.updated_at ?? "",
        }}
        files={files}
        commits={commits}
        comments={comments}
        diffContents={diffContents}
        user={userData}
        canMerge={canMerge}
        selectedFilePath={selectedFilePath}
      />
    </>
  );
}

function PullRequestFilesSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-4 h-12 animate-pulse rounded-lg border bg-muted/30" />
      <div
        className="flex overflow-hidden rounded-lg border"
        style={{ height: "min(70vh, 700px)" }}
      >
        <div className="w-64 shrink-0 animate-pulse border-r bg-muted/20" />
        <div className="flex-1 animate-pulse bg-muted/10" />
      </div>
    </div>
  );
}

export default function PullRequestFilesPage({ params }: PageProps) {
  return (
    <Suspense fallback={<PullRequestFilesSkeleton />}>
      <PullRequestFilesContent params={params} />
    </Suspense>
  );
}
