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
import {
  BookmarkSelector,
  CloneDropdown,
  LatestChange,
  PullRequestList,
  RepoFilePanel,
  RepoHeader,
} from "@/components/repo";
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
import { listFiles } from "@/lib/dal/repos/file";
import { listPullRequests } from "@/lib/dal/repos/pull-request";
import { createPullRequestAction } from "../actions";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ username: string; repo: string; bookmark: string }>;
}): Promise<Metadata> {
  const { username, repo, bookmark } = await params;
  const decodedBookmark = decodeURIComponent(bookmark);
  return {
    title: `${decodedBookmark} · ${username}/${repo}`,
  };
}

async function RepoContent({
  params,
}: {
  params: Promise<{ username: string; repo: string; bookmark: string }>;
}) {
  await connection();
  const { username, repo, bookmark: bookmarkSlug } = await params;
  const decodedBookmarkSlug = decodeURIComponent(bookmarkSlug);

  const { data: repository, error: repoError } =
    await resolveRepositoryBySlug(username, repo);

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const repositoryId = repository.id;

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
  const currentBookmark = bookmarks.find(
    (b) => b.name.replace(/\s+/g, "-") === decodedBookmarkSlug,
  );

  if (!currentBookmark) {
    notFound();
  }

  const [
    changesResult,
    filesResult,
    pullRequestsResult,
    currentUser,
    ownerUser,
  ] = await Promise.all([
      Effect.runPromise(
        listChanges(repositoryId, currentBookmark.id).pipe(
          Effect.map(({ changes }) => ({ data: changes, error: null })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({ data: [], error: String(e) });
          }),
        ),
      ),
      Effect.runPromise(
        listFiles(repositoryId, currentBookmark.id).pipe(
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

  const changes = changesResult.data;
  const files = filesResult.data;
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

  // Find README file at root level (case-insensitive, prefer .md over .txt)
  const getFileName = (path: string) => path.split("/").pop() ?? "";
  const readmeFile =
    files.find((f) => /^readme\.md$/i.test(getFileName(f.path ?? ""))) ??
    files.find((f) => /^readme\.txt$/i.test(getFileName(f.path ?? ""))) ??
    files.find((f) => /^readme$/i.test(getFileName(f.path ?? "")));

  let readmeContent: string | undefined;
  if (readmeFile?.path && currentBookmark.id) {
    readmeContent = await Effect.runPromise(
      Effect.gen(function* () {
        const headers = yield* getAuthHeaders;
        const apiUrl =
          process.env.API_URL || process.env.NEXT_PUBLIC_API_URL || "http://jutsu.local/api";
        const url = new URL(`${apiUrl}/files/content`);
        url.searchParams.set("repository_id", repositoryId);
        url.searchParams.set("bookmark_id", currentBookmark.id ?? "");
        url.searchParams.set("path", readmeFile.path ?? "");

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
      <SetBottomBar
        left={
          <>
            <HomeButton />
            <BackButton />
            <RepoButtons repoPath={`${username}/${repo}`} />
          </>
        }
        center={
          <>
            <CloneDropdown cloneUrl={cloneUrl} sshUrl={sshUrl} />
            <BookmarkSelector
              bookmarks={bookmarks}
              currentBookmark={currentBookmark.name}
              owner={username}
              repo={repo}
            />
          </>
        }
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

      <div className="mb-4 flex items-center gap-2">
        <BookmarkSelector
          bookmarks={bookmarks}
          currentBookmark={currentBookmark.name}
          owner={username}
          repo={repo}
        />
      </div>

      <div className="overflow-hidden rounded-lg border">
        <LatestChange
          owner={username}
          repo={repo}
          bookmarkName={currentBookmark.name}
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
          totalChanges={currentBookmark.commitCount ?? changes.length}
        />

        {currentBookmark.id && (
          <RepoFilePanel
            files={files}
            owner={username}
            repo={repo}
            repositoryId={repositoryId}
            bookmarkId={currentBookmark.id}
            readmePath={readmeFile?.path}
            readmeContent={readmeContent}
          />
        )}
      </div>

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
    <div className="mx-auto max-w-350 px-6 py-8">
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
  params: Promise<{ username: string; repo: string; bookmark: string }>;
}) {
  return (
    <main>
      <Suspense fallback={<RepoSkeleton />}>
        <RepoContent params={params} />
      </Suspense>
    </main>
  );
}
