import { Effect } from "effect";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import {
  BookmarkSelector,
  CloneDropdown,
  FileBrowser,
  LatestChange,
  PullRequestList,
  ReadmeViewer,
  RepoBottomBar,
  RepoHeader,
  RepoStarButton,
} from "@/components/repo";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { type RateLimitError, extractRateLimitError } from "@/lib/api/client";
import {
  getCachedCurrentUserWithAvatar,
  getCachedRepositoryBySlug,
} from "@/lib/dal/cached";
import { listBookmarks, listChanges } from "@/lib/dal/repos/change";
import { listFiles } from "@/lib/dal/repos/file";
import { listPullRequests } from "@/lib/dal/repos/pull-request";
import { listMyStarredRepositories } from "@/lib/dal/repos/repository";
import {
  createPullRequestAction,
  starRepositoryAction,
  unstarRepositoryAction,
} from "./actions";

async function RepoContent({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  await connection();
  const { username, repo } = await params;

  const { data: repository, error: repoError } =
    await getCachedRepositoryBySlug(username, repo);

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const repositoryId = repository.id;
  const defaultBookmarkId = repository.default_bookmark_id;

  let rateLimitError: RateLimitError | null = null;

  const bookmarksResult = await Effect.runPromise(
    listBookmarks(repositoryId).pipe(
      Effect.map((data) => ({ data, error: null })),
      Effect.catchAll((e) => {
        const rateLimit = extractRateLimitError(e);
        if (rateLimit) rateLimitError = rateLimit;
        return Effect.succeed({ data: [], error: String(e) });
      }),
    ),
  );

  const bookmarks = bookmarksResult.data;
  const currentBookmarkId = defaultBookmarkId ?? bookmarks[0]?.id;

  const [
    changesResult,
    filesResult,
    pullRequestsResult,
    currentUser,
    starsResult,
  ] = await Promise.all([
    Effect.runPromise(
      listChanges(repositoryId, currentBookmarkId).pipe(
        Effect.map((data) => ({ data, error: null })),
        Effect.catchAll((e) => {
          const rateLimit = extractRateLimitError(e);
          if (rateLimit) rateLimitError = rateLimit;
          return Effect.succeed({ data: [], error: String(e) });
        }),
      ),
    ),
    Effect.runPromise(
      listFiles(repositoryId, currentBookmarkId).pipe(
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
    Effect.runPromise(
      listMyStarredRepositories().pipe(
        Effect.map((data) => ({ data: data.data ?? [], error: null })),
        Effect.catchAll(() =>
          Effect.succeed({
            data: [] as Array<{ repository_id?: string }>,
            error: null,
          }),
        ),
      ),
    ),
  ]);

  const changes = changesResult.data;
  const files = filesResult.data;
  const pullRequestsRaw = pullRequestsResult.data;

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

  const latestChange = changes[0];
  const cloneUrl = `http://jutsu.local/${username}/${repo}.git`;
  const isLoggedIn = !!currentUser;
  const isStarred = starsResult.data.some(
    (star) => star.repository_id === repositoryId,
  );

  // Find README file at root level (case-insensitive, prefer .md over .txt)
  const getFileName = (path: string) => path.split("/").pop() ?? "";
  const readmeFile =
    files.find((f) => /^readme\.md$/i.test(getFileName(f.path ?? ""))) ??
    files.find((f) => /^readme\.txt$/i.test(getFileName(f.path ?? ""))) ??
    files.find((f) => /^readme$/i.test(getFileName(f.path ?? "")));

  return (
    <div className="mx-auto max-w-5xl px-6 py-8">
      <RateLimitToast error={rateLimitError} />
      <RepoBottomBar
        owner={username}
        repo={repo}
        cloneUrl={cloneUrl}
        repositoryId={repositoryId}
        isLoggedIn={isLoggedIn}
        isStarred={isStarred}
        user={currentUser}
        onStar={starRepositoryAction}
        onUnstar={unstarRepositoryAction}
      />
      <header className="mb-6 flex items-start justify-between gap-4">
        <RepoHeader
          owner={username}
          name={repo}
          description={repository.description ?? undefined}
          visibility={repository.visibility ?? "public"}
        />
        <div className="flex items-center gap-2">
          {isLoggedIn && (
            <RepoStarButton
              repositoryId={repositoryId}
              isStarred={isStarred}
              onStar={starRepositoryAction}
              onUnstar={unstarRepositoryAction}
            />
          )}
          <CloneDropdown cloneUrl={cloneUrl} />
        </div>
      </header>

      <div className="mb-4 flex items-center gap-2">
        <BookmarkSelector
          bookmarks={bookmarks}
          currentBookmark={bookmarks[0]?.name}
          owner={username}
          repo={repo}
        />
      </div>

      <div>
        <LatestChange
          owner={username}
          repo={repo}
          bookmarkName={bookmarks[0]?.name}
          change={
            latestChange
              ? {
                  changeId: latestChange.changeId,
                  commitId: latestChange.commitId,
                  description: latestChange.description,
                  timestamp: latestChange.timestamp,
                  authorUsername:
                    latestChange.authors[0]?.username ??
                    latestChange.authors[0]?.name,
                }
              : undefined
          }
          totalChanges={changes.length}
        />
        <FileBrowser
          files={files}
          owner={username}
          repo={repo}
          hasHeader={!!latestChange}
        />
      </div>

      {readmeFile?.path && currentBookmarkId && (
        <ReadmeViewer
          fileName={readmeFile.path}
          repositoryId={repositoryId}
          bookmarkId={currentBookmarkId}
        />
      )}

      <div className="mt-8">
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
    </div>
  );
}

function RepoSkeleton() {
  return (
    <div className="mx-auto max-w-5xl px-6 py-8">
      <div className="mb-6 flex items-start justify-between gap-4">
        <div className="space-y-2">
          <div className="h-7 w-48 animate-pulse rounded bg-muted" />
          <div className="h-4 w-64 animate-pulse rounded bg-muted" />
        </div>
        <div className="h-8 w-20 animate-pulse rounded bg-muted" />
      </div>
      <div className="mb-4">
        <div className="h-8 w-28 animate-pulse rounded bg-muted" />
      </div>
      <div className="overflow-hidden rounded-lg border">
        <div className="h-10 animate-pulse border-b bg-muted/30" />
        <div className="divide-y">
          <div className="h-11 animate-pulse bg-muted/10" />
          <div className="h-11 animate-pulse bg-muted/10" />
          <div className="h-11 animate-pulse bg-muted/10" />
          <div className="h-11 animate-pulse bg-muted/10" />
        </div>
      </div>
    </div>
  );
}

export default function Page({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  return (
    <main>
      <Suspense fallback={<RepoSkeleton />}>
        <RepoContent params={params} />
      </Suspense>
    </main>
  );
}
