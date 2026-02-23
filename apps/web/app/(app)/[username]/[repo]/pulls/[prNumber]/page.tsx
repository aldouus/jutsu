import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { SetBottomBar } from "@/components/layout";
import {
  AuthButtons,
  BackButton,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { PullRequestOverview } from "@/components/pull-request/pull-request-overview";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { query } from "@/lib/api/runner";
import { getCurrentUser } from "@/lib/auth";
import { resolveRepositoryBySlug } from "@/lib/dal/cached";
import { listBookmarks } from "@/lib/dal/repos/change";
import {
  getPullRequestByNumber,
  getPullRequestCommits,
  getPullRequestFiles,
} from "@/lib/dal/repos/pull-request";
import { listReviewComments } from "@/lib/dal/repos/review-comment";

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
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, prNumber } = await params;

  return {
    title: `PR #${prNumber} - ${username}/${repo}`,
    description: `View pull request #${prNumber} in ${username}/${repo}`,
  };
}

async function PullRequestOverviewContent({ params }: PageProps) {
  await connection();
  const { username, repo, prNumber } = await params;
  const prNum = Number.parseInt(prNumber, 10);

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

  const [commitsResult, filesResult, commentsResult, bookmarks] =
    await Effect.runPromise(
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
          listBookmarks(repository.id).pipe(
            Effect.catchAll(() => Effect.succeed([])),
          ),
        ] as const,
        { concurrency: "unbounded" },
      ),
    );

  const commits = commitsResult.commits.map((c) => ({
    sha: c.sha,
    message: c.message,
    authorName: c.author_name,
    authorEmail: c.author_email,
    authoredAt: c.authored_at,
  }));

  const files = filesResult.files;
  const reviewComments = commentsResult.data ?? [];

  const sourceBookmark = bookmarks.find(
    (b) => b.id === pullRequest.source_bookmark_id,
  );
  const targetBookmark = bookmarks.find(
    (b) => b.id === pullRequest.target_bookmark_id,
  );

  const ownerUser = await Effect.runPromise(
    fetchUserWithAvatar(repository.owner_user_id ?? "").pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );
  const ownerAvatarUrl =
    ownerUser?.avatar_urls?.["512"] ?? ownerUser?.avatar_urls?.["64"];

  const authorUser = pullRequest.author_id
    ? await Effect.runPromise(
        fetchUserWithAvatar(pullRequest.author_id).pipe(
          Effect.catchAll(() => Effect.succeed(null)),
        ),
      )
    : null;
  const authorAvatarUrl =
    authorUser?.avatar_urls?.["512"] ?? authorUser?.avatar_urls?.["64"];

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

  const author = {
    id: pullRequest.author_id ?? "",
    username: authorUser?.username ?? username,
    avatarUrl: authorAvatarUrl,
  };

  const userData = user
    ? {
        id: user.id ?? "",
        username: user.username ?? "",
        avatarUrl: userAvatarUrl,
      }
    : null;

  const repoPath = `${username}/${repo}`;
  const firstFile = files[0];
  const filesPath = firstFile
    ? `/${username}/${repo}/pulls/${prNumber}/files/${firstFile.path}`
    : null;

  return (
    <>
      <RateLimitToast error={rateLimitError} />
      <SetBottomBar
        left={
          <>
            <HomeButton />
            <BackButton />
            <RepoButtons repoPath={repoPath} />
          </>
        }
        right={<AuthButtons />}
      />
      <PullRequestOverview
        owner={owner}
        repoName={repo}
        pullRequest={{
          id: prId,
          number: pullRequest.number,
          title: pullRequest.title ?? "",
          description: pullRequest.description ?? undefined,
          status:
            (pullRequest.status as "open" | "closed" | "merged") ?? "open",
          authorId: pullRequest.author_id ?? "",
          repositoryId: pullRequest.repository_id ?? "",
          sourceBookmarkId: pullRequest.source_bookmark_id ?? "",
          targetBookmarkId: pullRequest.target_bookmark_id ?? "",
          sourceBookmarkName: sourceBookmark?.name,
          targetBookmarkName: targetBookmark?.name,
          mergedAt: pullRequest.merged_at ?? undefined,
          mergedBy: pullRequest.merged_by ?? undefined,
          closedAt: pullRequest.closed_at ?? undefined,
          insertedAt: pullRequest.inserted_at ?? "",
          updatedAt: pullRequest.updated_at ?? "",
        }}
        author={author}
        commits={commits}
        comments={[]}
        reviewComments={reviewComments}
        user={userData}
        files={files}
        filesPath={filesPath}
      />
    </>
  );
}

function PullRequestOverviewSkeleton() {
  return (
    <div className="mx-auto max-w-4xl px-6 py-8">
      <div className="mb-6 space-y-3">
        <div className="h-8 w-3/4 animate-pulse rounded bg-muted" />
        <div className="h-5 w-1/2 animate-pulse rounded bg-muted/60" />
      </div>
      <div className="space-y-4">
        <div className="h-40 animate-pulse rounded-lg border bg-muted/10" />
        <div className="h-px bg-border" />
        <div className="space-y-3 pl-6">
          <div className="h-12 animate-pulse rounded bg-muted/10" />
          <div className="h-12 animate-pulse rounded bg-muted/10" />
          <div className="h-12 animate-pulse rounded bg-muted/10" />
        </div>
      </div>
    </div>
  );
}

export default function PullRequestPage({ params }: PageProps) {
  return (
    <Suspense fallback={<PullRequestOverviewSkeleton />}>
      <PullRequestOverviewContent params={params} />
    </Suspense>
  );
}
