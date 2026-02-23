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
  FileBrowser,
  RepoHeader,
} from "@/components/repo";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { getCloneUrl, getSshCloneUrl } from "@/lib/constants";
import {
  getCachedUserByUsername,
  resolveRepositoryBySlug,
} from "@/lib/dal/cached";
import { listBookmarks } from "@/lib/dal/repos/change";
import { listFiles } from "@/lib/dal/repos/file";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    path: string[];
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, path: pathParts } = await params;
  const currentPath = pathParts.join("/");
  return {
    title: `${currentPath} · ${username}/${repo}`,
  };
}

async function TreeContent({ params }: PageProps) {
  await connection();
  const { username, repo, path: pathParts } = await params;
  const currentPath = pathParts.join("/");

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

  const files = filesResult.data;
  const ownerUser = await getCachedUserByUsername(username);
  const ownerData = ownerUser.data ?? undefined;
  const cloneUrl = getCloneUrl(username, repo);
  const sshUrl = getSshCloneUrl(username, repo);

  const breadcrumbs = currentPath.split("/").filter(Boolean);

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

      <div className="mb-4 flex items-center gap-2">
        <BookmarkSelector
          bookmarks={bookmarks}
          currentBookmark={bookmarks[0]?.name}
          owner={username}
          repo={repo}
        />
      </div>

      {breadcrumbs.length > 0 && (
        <nav className="mb-4 text-sm">
          <ol className="flex items-center gap-1">
            <li>
              <a
                href={`/${username}/${repo}`}
                className="text-primary hover:underline"
              >
                {repo}
              </a>
            </li>
            {breadcrumbs.map((part, i) => (
              <li key={part} className="flex items-center gap-1">
                <span className="text-muted-foreground">/</span>
                {i < breadcrumbs.length - 1 ? (
                  <a
                    href={`/${username}/${repo}/tree/${breadcrumbs.slice(0, i + 1).join("/")}`}
                    className="text-primary hover:underline"
                  >
                    {part}
                  </a>
                ) : (
                  <span>{part}</span>
                )}
              </li>
            ))}
          </ol>
        </nav>
      )}

      <FileBrowser
        files={files}
        owner={username}
        repo={repo}
        currentPath={currentPath}
      />
    </div>
  );
}

function TreeSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-6 h-7 w-48 animate-pulse rounded bg-muted" />
      <div className="mb-4 h-8 w-28 animate-pulse rounded bg-muted" />
      <div className="overflow-hidden rounded-lg border">
        <div className="divide-y">
          <div className="h-11 animate-pulse bg-muted/10" />
          <div className="h-11 animate-pulse bg-muted/10" />
          <div className="h-11 animate-pulse bg-muted/10" />
        </div>
      </div>
    </div>
  );
}

export default function TreePage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<TreeSkeleton />}>
        <TreeContent params={params} />
      </Suspense>
    </main>
  );
}
