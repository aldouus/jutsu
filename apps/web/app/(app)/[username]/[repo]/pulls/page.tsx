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
import { CloneDropdown, PullRequestList, RepoHeader } from "@/components/repo";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { getCloneUrl, getSshCloneUrl } from "@/lib/constants";
import {
  getCachedCurrentUserWithAvatar,
  getCachedUserByUsername,
  resolveRepositoryBySlug,
} from "@/lib/dal/cached";
import { listBookmarks } from "@/lib/dal/repos/change";
import { listPullRequests } from "@/lib/dal/repos/pull-request";
import { createPullRequestAction } from "../actions";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo } = await params;
  return {
    title: `Pull Requests · ${username}/${repo}`,
  };
}

async function PullsContent({ params }: PageProps) {
  await connection();
  const { username, repo } = await params;

  const { data: repository, error: repoError } = await resolveRepositoryBySlug(
    username,
    repo,
  );

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const repositoryId = repository.id;

  let rateLimitError: RateLimitError | null = null;

  const [bookmarksResult, pullRequestsResult, currentUser, ownerUser] =
    await Promise.all([
      Effect.runPromise(
        listBookmarks(repositoryId).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({ data: [], error: String(e) });
          }),
        ),
      ),
      Effect.runPromise(
        listPullRequests(repositoryId).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({ data: [], error: String(e) });
          }),
        ),
      ),
      getCachedCurrentUserWithAvatar(),
      getCachedUserByUsername(username),
    ]);

  const bookmarks = bookmarksResult.data;
  const pullRequestsRaw = pullRequestsResult.data;
  const ownerData = ownerUser.data ?? undefined;

  const unwrappedPRs =
    pullRequestsRaw &&
    typeof pullRequestsRaw === "object" &&
    "data" in pullRequestsRaw
      ? (pullRequestsRaw as { data: unknown }).data
      : pullRequestsRaw;
  const pullRequestsArray = Array.isArray(unwrappedPRs) ? unwrappedPRs : [];

  const pullRequests = pullRequestsArray.map((pr) => {
    const sourceBookmark = bookmarks.find(
      (b) => b.id === pr.source_bookmark_id,
    );
    const targetBookmark = bookmarks.find(
      (b) => b.id === pr.target_bookmark_id,
    );
    return {
      id: pr.id ?? "",
      number: pr.number,
      title: pr.title ?? "",
      status: (pr.status as "open" | "closed" | "merged") ?? "open",
      authorUsername: undefined,
      sourceBookmarkName: sourceBookmark?.name,
      targetBookmarkName: targetBookmark?.name,
      insertedAt: pr.inserted_at ?? new Date().toISOString(),
      updatedAt: pr.updated_at ?? new Date().toISOString(),
    };
  });

  const cloneUrl = getCloneUrl(username, repo);
  const sshUrl = getSshCloneUrl(username, repo);
  const isLoggedIn = !!currentUser;

  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <RateLimitToast error={rateLimitError} />
      <SetBottomBar
        left={
          <>
            <HomeButton />
            <BackButton />
            <RepoButtons repoPath={`${username}/${repo}`} />
          </>
        }
        center={<CloneDropdown cloneUrl={cloneUrl} sshUrl={sshUrl} />}
        right={<AuthButtons />}
      />
      <header className="mb-6">
        <RepoHeader
          owner={username}
          name={repo}
          description={repository.description ?? undefined}
          visibility={repository.visibility ?? "public"}
          ownerData={ownerData}
        />
      </header>

      <PullRequestList
        owner={username}
        repo={repo}
        repositoryId={repositoryId}
        bookmarks={bookmarks}
        pullRequests={pullRequests}
        canCreatePullRequest={isLoggedIn}
        onCreatePullRequest={createPullRequestAction}
      />
    </div>
  );
}

function PullsSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-6 flex items-start justify-between gap-4">
        <div className="space-y-2">
          <div className="h-7 w-48 animate-pulse rounded bg-muted" />
          <div className="h-4 w-64 animate-pulse rounded bg-muted" />
        </div>
        <div className="h-8 w-20 animate-pulse rounded bg-muted" />
      </div>
      <div className="overflow-hidden rounded-lg border">
        <div className="h-10 animate-pulse border-b bg-muted/30" />
        <div className="divide-y">
          <div className="h-14 animate-pulse bg-muted/10" />
          <div className="h-14 animate-pulse bg-muted/10" />
          <div className="h-14 animate-pulse bg-muted/10" />
        </div>
      </div>
    </div>
  );
}

export default function PullsPage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<PullsSkeleton />}>
        <PullsContent params={params} />
      </Suspense>
    </main>
  );
}
