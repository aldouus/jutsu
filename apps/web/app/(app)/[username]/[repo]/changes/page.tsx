import { Effect } from "effect";
import { GitCommitIcon } from "lucide-react";
import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { SetBottomBar } from "@/components/layout";
import {
  AuthButtons,
  BackButton,
  FileNavigation,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { Avatar, AvatarFallback } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { resolveRepositoryBySlug } from "@/lib/dal/cached";
import { listBookmarks, listChanges } from "@/lib/dal/repos/change";
import {
  getConventionalCommitColor,
  parseConventionalCommit,
} from "@/lib/types/change";
import { formatRelativeTime } from "@/lib/utils";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
  }>;
  searchParams: Promise<{
    cursor?: string;
    prev?: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo } = await params;
  return {
    title: `Changes - ${username}/${repo}`,
    description: `View all changes in ${username}/${repo}`,
  };
}

async function ChangesContent({ params, searchParams }: PageProps) {
  await connection();
  const { username, repo } = await params;
  const { cursor, prev } = await searchParams;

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
  const currentBookmark = bookmarks.find((b) => b.id === currentBookmarkId);
  const bookmarkSlug = currentBookmark?.name
    ? encodeURIComponent(currentBookmark.name.replace(/\s+/g, "-"))
    : null;

  const changesResult = await Effect.runPromise(
    listChanges(repositoryId, currentBookmarkId, { cursor }).pipe(
      Effect.map((data) => ({ data, error: null })),
      Effect.catchAll((e) => {
        const rateLimit = extractRateLimitError(e);
        if (rateLimit) rateLimitError = rateLimit;
        return Effect.succeed({
          data: { changes: [], nextCursor: undefined } as {
            changes: never[];
            nextCursor: string | undefined;
          },
          error: String(e),
        });
      }),
    ),
  );

  const { changes, nextCursor } = changesResult.data;
  const basePath = `/${username}/${repo}/changes`;

  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8 pb-24">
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
          cursor || nextCursor ? (
            <FileNavigation
              previousHref={
                cursor
                  ? prev
                    ? `${basePath}?cursor=${prev}`
                    : basePath
                  : undefined
              }
              nextHref={
                nextCursor
                  ? `${basePath}?cursor=${nextCursor}${cursor ? `&prev=${cursor}` : ""}`
                  : undefined
              }
              hasPrevious={!!cursor}
              hasNext={!!nextCursor}
            />
          ) : undefined
        }
        right={<AuthButtons />}
      />
      <header className="mb-6">
        <div className="mb-2 flex items-center gap-2 text-muted-foreground text-sm">
          <Link
            href={`/${username}`}
            className="hover:text-foreground hover:underline"
          >
            {username}
          </Link>
          <span>/</span>
          <Link
            href={`/${username}/${repo}`}
            className="hover:text-foreground hover:underline"
          >
            {repo}
          </Link>
        </div>
        <h1 className="flex items-center gap-2 font-semibold text-2xl">
          <GitCommitIcon className="size-6" />
          Changes
        </h1>
        <p className="mt-1 text-muted-foreground">
          Changes on{" "}
          <span className="font-medium text-foreground">
            {currentBookmark?.name ?? "main"}
          </span>
        </p>
      </header>

      {changes.length === 0 ? (
        <div className="rounded-lg border border-dashed p-8 text-center">
          <GitCommitIcon className="mx-auto size-10 text-muted-foreground/50" />
          <p className="mt-2 text-muted-foreground">No changes yet</p>
        </div>
      ) : (
        <>
          <div className="divide-y rounded-lg border">
            {changes.map((change) => {
              const firstLine =
                change.description.split("\n")[0] || "No description";
              const parsed = parseConventionalCommit(firstLine);
              const author = change.authors[0];
              const changeUrl = bookmarkSlug
                ? `/${username}/${repo}/${bookmarkSlug}/change/${change.changeId}`
                : `/${username}/${repo}/change/${change.changeId}`;

              return (
                <div
                  key={change.changeId}
                  className="flex items-start gap-4 p-4 transition-colors hover:bg-muted/30"
                >
                  <Avatar className="mt-0.5 size-8">
                    <AvatarFallback className="text-xs">
                      {(author?.username ?? author?.name)
                        ?.slice(0, 2)
                        .toUpperCase() ?? "?"}
                    </AvatarFallback>
                  </Avatar>

                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      {parsed.type && (
                        <Badge
                          variant={getConventionalCommitColor(parsed.type)}
                          className="text-xs"
                        >
                          {parsed.type}
                          {parsed.scope && `(${parsed.scope})`}
                        </Badge>
                      )}
                      <Link
                        href={changeUrl}
                        className="truncate font-medium hover:text-primary hover:underline"
                      >
                        {parsed.type ? parsed.message : firstLine}
                      </Link>
                    </div>
                    <div className="mt-1 flex items-center gap-2 text-muted-foreground text-sm">
                      <span>
                        {author?.username ?? author?.name ?? "Unknown"}
                      </span>
                      <span>·</span>
                      <span>{formatRelativeTime(change.timestamp)}</span>
                    </div>
                  </div>

                  <Link
                    href={changeUrl}
                    className="flex shrink-0 items-center gap-1.5 font-mono text-muted-foreground text-xs hover:text-primary"
                  >
                    <GitCommitIcon className="size-3.5" />
                    {change.changeId.slice(0, 7)}
                  </Link>
                </div>
              );
            })}
          </div>
        </>
      )}
    </div>
  );
}

function ChangesSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <header className="mb-6">
        <div className="mb-2 h-4 w-32 animate-pulse rounded bg-muted" />
        <div className="h-8 w-40 animate-pulse rounded bg-muted" />
        <div className="mt-2 h-4 w-48 animate-pulse rounded bg-muted" />
      </header>
      <div className="divide-y rounded-lg border">
        {Array.from({ length: 5 }).map((_, i) => (
          <div key={`skeleton-${i}`} className="flex items-start gap-4 p-4">
            <div className="size-8 animate-pulse rounded-full bg-muted" />
            <div className="flex-1 space-y-2">
              <div className="h-5 w-3/4 animate-pulse rounded bg-muted" />
              <div className="h-4 w-1/3 animate-pulse rounded bg-muted" />
            </div>
            <div className="h-4 w-16 animate-pulse rounded bg-muted" />
          </div>
        ))}
      </div>
    </div>
  );
}

export default function ChangesPage({ params, searchParams }: PageProps) {
  return (
    <main>
      <Suspense fallback={<ChangesSkeleton />}>
        <ChangesContent params={params} searchParams={searchParams} />
      </Suspense>
    </main>
  );
}
