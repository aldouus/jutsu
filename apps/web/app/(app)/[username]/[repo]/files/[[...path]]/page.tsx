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
  FileContentViewer,
  FileTree,
  RepoHeader,
} from "@/components/repo";
import { FilesLayout } from "@/components/repo/files-layout";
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
    path?: string[];
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, path: pathParts } = await params;
  const filePath = pathParts?.join("/") ?? "";
  const fileName = filePath ? (filePath.split("/").pop() ?? "") : "";
  return {
    title: fileName
      ? `${fileName} · ${username}/${repo}`
      : `Files · ${username}/${repo}`,
  };
}

async function FilesContent({ params }: PageProps) {
  await connection();
  const { username, repo, path: pathParts } = await params;
  const filePath = pathParts?.join("/") ?? "";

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

  const selectedFile = filePath ? files.find((f) => f.path === filePath) : null;

  const fileName = filePath ? (filePath.split("/").pop() ?? "") : "";

  return (
    <div className="flex h-[calc(100vh-4rem)] flex-col">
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
      <header className="shrink-0 border-b px-4 py-4 md:px-6">
        <div className="mx-auto flex max-w-[1400px] flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
          <RepoHeader
            owner={username}
            name={repo}
            description={repository.description ?? undefined}
            visibility={repository.visibility ?? "public"}
            ownerData={ownerData}
          />
          <BookmarkSelector
            bookmarks={bookmarks}
            currentBookmark={bookmarks[0]?.name}
            owner={username}
            repo={repo}
          />
        </div>
      </header>

      <FilesLayout
        sidebar={
          <FileTree
            files={files}
            owner={username}
            repo={repo}
            selectedPath={filePath}
          />
        }
      >
        {selectedFile ? (
          <FileContentViewer
            fileName={fileName}
            blobId={selectedFile.blob_id}
          />
        ) : (
          <div className="flex h-full items-center justify-center text-muted-foreground">
            <p>Select a file to view its contents</p>
          </div>
        )}
      </FilesLayout>
    </div>
  );
}

function FilesSkeleton() {
  return (
    <div className="flex h-[calc(100vh-4rem)] flex-col">
      <header className="shrink-0 border-b px-4 py-4 md:px-6">
        <div className="mx-auto flex max-w-[1400px] flex-col gap-3 sm:flex-row sm:items-start sm:justify-between">
          <div className="space-y-2">
            <div className="h-7 w-48 animate-pulse rounded bg-muted" />
            <div className="h-4 w-64 animate-pulse rounded bg-muted" />
          </div>
          <div className="h-8 w-28 animate-pulse rounded bg-muted" />
        </div>
      </header>
      <div className="flex min-h-0 flex-1">
        <aside className="hidden w-64 shrink-0 border-r bg-muted/20 p-4 md:block">
          <div className="space-y-2">
            <div className="h-6 w-32 animate-pulse rounded bg-muted" />
            <div className="h-6 w-24 animate-pulse rounded bg-muted pl-4" />
            <div className="h-6 w-28 animate-pulse rounded bg-muted pl-4" />
            <div className="h-6 w-20 animate-pulse rounded bg-muted" />
          </div>
        </aside>
        <main className="min-w-0 flex-1 p-8">
          <div className="h-8 w-48 animate-pulse rounded bg-muted" />
        </main>
      </div>
    </div>
  );
}

export default function FilesPage({ params }: PageProps) {
  return (
    <Suspense fallback={<FilesSkeleton />}>
      <FilesContent params={params} />
    </Suspense>
  );
}
