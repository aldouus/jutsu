import { env } from "node:process";
import { Effect } from "effect";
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
import { BookmarkSelector, CloneDropdown, RepoHeader } from "@/components/repo";
import {
  Breadcrumb,
  BreadcrumbItem,
  BreadcrumbLink,
  BreadcrumbList,
  BreadcrumbPage,
  BreadcrumbSeparator,
} from "@/components/ui/breadcrumb";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import {
  getCachedUserByUsername,
  resolveRepositoryBySlug,
} from "@/lib/dal/cached";
import { listBookmarks } from "@/lib/dal/repos/change";
import { listFiles } from "@/lib/dal/repos/file";
import { FileViewerClient } from "./file-viewer-client";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    path: string[];
  }>;
}

async function BlobContent({ params }: PageProps) {
  await connection();
  const { username, repo, path: pathParts } = await params;
  const filePath = pathParts.join("/");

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

  const filesResult = await Effect.runPromise(
    listFiles(repositoryId, currentBookmarkId).pipe(
      Effect.map((data) => ({ data, error: null })),
      Effect.catchAll((e) => {
        const rateLimit = extractRateLimitError(e);
        if (rateLimit) rateLimitError = rateLimit;
        return Effect.succeed({ data: [], error: String(e) });
      }),
    ),
  );

  const file = filesResult.data.find((f) => f.path === filePath);
  if (!file) {
    notFound();
  }

  const ownerUser = await getCachedUserByUsername(username);
  const ownerData = ownerUser.data ?? undefined;
  const cloneUrl = `${env.NEXT_PUBLIC_APP_URL}/${username}/${repo}.git`;
  const sshUrl = `git@${new URL(env.NEXT_PUBLIC_APP_URL || "http://jutsu.local").hostname}:${username}/${repo}.git`;
  const breadcrumbs = filePath.split("/").filter(Boolean);
  const fileName = breadcrumbs[breadcrumbs.length - 1] ?? "";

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
        center={
          <>
            <CloneDropdown cloneUrl={cloneUrl} sshUrl={sshUrl} />
            <BookmarkSelector
              bookmarks={bookmarks}
              currentBookmark={currentBookmarkId}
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
          currentBookmark={bookmarks[0]?.name}
          owner={username}
          repo={repo}
        />
      </div>

      <Breadcrumb className="mb-4">
        <BreadcrumbList>
          <BreadcrumbItem>
            <BreadcrumbLink href={`/${username}/${repo}`}>
              {repo}
            </BreadcrumbLink>
          </BreadcrumbItem>
          {breadcrumbs.map((part, i) => (
            <BreadcrumbItem key={part}>
              <BreadcrumbSeparator>/</BreadcrumbSeparator>
              {i < breadcrumbs.length - 1 ? (
                <BreadcrumbLink
                  href={`/${username}/${repo}/tree/${breadcrumbs.slice(0, i + 1).join("/")}`}
                >
                  {part}
                </BreadcrumbLink>
              ) : (
                <BreadcrumbPage>{part}</BreadcrumbPage>
              )}
            </BreadcrumbItem>
          ))}
        </BreadcrumbList>
      </Breadcrumb>

      <FileViewerClient
        fileName={fileName}
        filePath={filePath}
        repositoryId={repositoryId}
        bookmarkId={currentBookmarkId ?? ""}
        owner={username}
        repo={repo}
      />
    </div>
  );
}

function BlobSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-6 h-7 w-48 animate-pulse rounded bg-muted" />
      <div className="mb-4 h-8 w-28 animate-pulse rounded bg-muted" />
      <div className="mb-4 h-5 w-64 animate-pulse rounded bg-muted" />
      <div className="overflow-hidden rounded-lg border">
        <div className="h-10 animate-pulse border-b bg-muted/30" />
        <div className="h-96 animate-pulse bg-muted/10" />
      </div>
    </div>
  );
}

export default function BlobPage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<BlobSkeleton />}>
        <BlobContent params={params} />
      </Suspense>
    </main>
  );
}
