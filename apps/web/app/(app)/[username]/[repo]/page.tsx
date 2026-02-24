import { Effect } from "effect";
import { ArrowLeftIcon, GitCommitHorizontalIcon } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import {
  BookmarkSelector,
  LatestChange,
  RepoBottomBar,
  RepoFilePanel,
  RepoHeader,
} from "@/components/repo";
import { Button } from "@/components/ui/button";
import {
  Empty,
  EmptyContent,
  EmptyDescription,
  EmptyHeader,
  EmptyMedia,
  EmptyTitle,
} from "@/components/ui/empty";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { getAuthHeaders } from "@/lib/auth/server";
import { getCloneUrl, getSshCloneUrl } from "@/lib/constants";
import {
  getCachedCurrentUserWithAvatar,
  getCachedUserByUsername,
  resolveRepositoryBySlug,
} from "@/lib/dal/cached";
import { listBookmarks, listChanges } from "@/lib/dal/repos/change";
import { listFiles, listTree } from "@/lib/dal/repos/file";
import { listPullRequests } from "@/lib/dal/repos/pull-request";
import { listMyStarredRepositories } from "@/lib/dal/repos/repository";
import { starRepositoryAction, unstarRepositoryAction } from "./actions";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}): Promise<Metadata> {
  const { username, repo } = await params;
  const { data: repository } = await resolveRepositoryBySlug(username, repo);
  return {
    title: `${username}/${repo}`,
    description: repository?.description ?? `${username}/${repo} on Jutsu`,
  };
}

async function RepoContent({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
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
    treeResult,
    pullRequestsResult,
    currentUser,
    starsResult,
    ownerUser,
  ] = await Effect.runPromise(
    Effect.all(
      [
        listChanges(repositoryId, currentBookmarkId).pipe(
          Effect.map(({ changes }) => ({ data: changes, error: null })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({ data: [], error: String(e) });
          }),
        ),

        listFiles(repositoryId, currentBookmarkId).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({ data: [], error: String(e) });
          }),
        ),

        currentBookmarkId
          ? listTree(repositoryId, currentBookmarkId).pipe(
              Effect.map((data) => ({ data, error: null })),
              Effect.catchAll(() =>
                Effect.succeed({
                  data: [] as Array<{
                    name: string;
                    path: string;
                    type: string;
                  }>,
                  error: null,
                }),
              ),
            )
          : Effect.succeed({
              data: [] as Array<{ name: string; path: string; type: string }>,
              error: null,
            }),

        listPullRequests(repositoryId).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({ data: [], error: String(e) });
          }),
        ),

        Effect.promise(() => getCachedCurrentUserWithAvatar()),

        listMyStarredRepositories().pipe(
          Effect.map((data) => ({ data: data.data ?? [], error: null })),
          Effect.catchAll(() =>
            Effect.succeed({
              data: [] as Array<{ repository_id?: string }>,
              error: null,
            }),
          ),
        ),

        Effect.promise(() => getCachedUserByUsername(username)),
      ] as const,
      { concurrency: "unbounded" },
    ),
  );

  const changes = changesResult.data;
  const files = filesResult.data;
  const treeEntries = treeResult.data;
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

  const latestChange = changes[0];
  const cloneUrl = getCloneUrl(username, repo);
  const sshUrl = getSshCloneUrl(username, repo);
  const isLoggedIn = !!currentUser;
  const isStarred = starsResult.data.some(
    (star) => star.repository_id === repositoryId,
  );

  const readmeEntry =
    treeEntries.find(
      (e) => /^readme\.md$/i.test(e.name) && e.type === "blob",
    ) ??
    treeEntries.find(
      (e) => /^readme\.txt$/i.test(e.name) && e.type === "blob",
    ) ??
    treeEntries.find((e) => /^readme$/i.test(e.name) && e.type === "blob");

  let readmeContent: string | undefined;
  const readmePath = readmeEntry?.path;
  if (readmePath) {
    readmeContent = await Effect.runPromise(
      Effect.gen(function* () {
        const headers = yield* getAuthHeaders;
        const apiUrl =
          process.env.API_URL ||
          process.env.NEXT_PUBLIC_API_URL ||
          "http://jutsu.local/api";
        const url = new URL(`${apiUrl}/files/content`);
        url.searchParams.set("repository_id", repositoryId);
        url.searchParams.set("bookmark_id", currentBookmarkId ?? "");
        url.searchParams.set("path", readmePath);
        url.searchParams.set("max_bytes", "262144");

        const response = yield* Effect.tryPromise(() =>
          fetch(url.toString(), {
            headers: { Authorization: headers.Authorization ?? "" },
            cache: "no-store",
          }),
        );

        if (!response.ok) return yield* Effect.fail("fetch failed");
        return yield* Effect.tryPromise(() => response.text());
      }).pipe(Effect.catchAll(() => Effect.succeed(undefined))),
    );
  }

  return (
    <div className="mx-auto max-w-350 px-6 py-8">
      <RateLimitToast error={rateLimitError} />
      <RepoBottomBar
        owner={username}
        repo={repo}
        cloneUrl={cloneUrl}
        sshUrl={sshUrl}
        repositoryId={repositoryId}
        isLoggedIn={isLoggedIn}
        isStarred={isStarred}
        bookmarks={bookmarks}
        currentBookmark={bookmarks[0]?.name}
        user={currentUser}
        onStar={starRepositoryAction}
        onUnstar={unstarRepositoryAction}
      />
      {files.length === 0 && treeEntries.length === 0 ? (
        <Empty>
          <EmptyHeader>
            <EmptyMedia variant="icon">
              <GitCommitHorizontalIcon />
            </EmptyMedia>
            <EmptyTitle>This repository is empty</EmptyTitle>
            <EmptyDescription>
              Push your first change to get started.
            </EmptyDescription>
          </EmptyHeader>
          <EmptyContent>
            <Button
              variant="outline"
              size="sm"
              render={<Link href={`/${username}`} />}
            >
              <ArrowLeftIcon className="size-4" />
              Go back
            </Button>
          </EmptyContent>
        </Empty>
      ) : (
        <>
          <header className="mb-6">
            <RepoHeader
              owner={username}
              name={repo}
              description={repository.description ?? undefined}
              visibility={repository.visibility ?? "public"}
              ownerData={ownerData}
            />
          </header>

          <div className="mb-4 flex items-center gap-2">
            <BookmarkSelector
              bookmarks={bookmarks}
              currentBookmark={bookmarks[0]?.name}
              owner={username}
              repo={repo}
            />
          </div>

          <div className="overflow-hidden rounded-lg border">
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
                      authorAvatarUrl: latestChange.authors[0]?.avatarUrl,
                      authorName: latestChange.authors[0]?.name,
                    }
                  : undefined
              }
              totalChanges={
                bookmarks.find((b) => b.id === currentBookmarkId)
                  ?.commitCount ?? changes.length
              }
            />

            {currentBookmarkId && (
              <RepoFilePanel
                files={files}
                treeEntries={treeEntries}
                owner={username}
                repo={repo}
                repositoryId={repositoryId}
                bookmarkId={currentBookmarkId}
                readmePath={readmePath}
                readmeContent={readmeContent}
              />
            )}
          </div>
        </>
      )}
    </div>
  );
}

function RepoSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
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
