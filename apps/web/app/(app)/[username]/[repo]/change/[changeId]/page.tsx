import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { ChangePageClient } from "@/components/change/change-page-client";
import { getCurrentUser } from "@/lib/auth";
import {
  getChange,
  listBookmarks,
  getChangeDiff,
} from "@/lib/dal/repos/change";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    changeId: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, changeId } = await params;
  return {
    title: `${changeId.slice(0, 8)} - ${username}/${repo}`,
    description: `View change ${changeId} in ${username}/${repo}`,
  };
}

async function ChangePageContent({ params }: PageProps) {
  await connection();
  const { username, repo, changeId } = await params;

  const repository = await Effect.runPromise(
    getRepositoryBySlug(username, repo).pipe(
      Effect.catchTag("ApiError", (e) => {
        if (e.status === 404) {
          notFound();
        }
        return Effect.fail(e);
      }),
    ),
  );

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  const [change, bookmarks, diffContents] = await Promise.all([
    Effect.runPromise(
      getChange(repository.id ?? "", changeId).pipe(
        Effect.catchTag("ApiError", (e) => {
          if (e.status === 404) {
            notFound();
          }
          return Effect.fail(e);
        }),
      ),
    ),
    Effect.runPromise(
      listBookmarks(repository.id ?? "").pipe(
        Effect.catchAll(() => Effect.succeed([])),
      ),
    ),
    Effect.runPromise(
      getChangeDiff(repository.id ?? "", changeId).pipe(
        Effect.catchAll(() => Effect.succeed({})),
      ),
    ),
  ]);

  const owner = {
    username,
    avatarUrl: undefined,
  };

  const userData = user
    ? {
        id: user.id ?? "",
        username: user.username ?? "",
        avatarUrl: undefined,
      }
    : null;

  const currentBookmark = bookmarks.length > 0 ? bookmarks[0]?.id : undefined;

  return (
    <ChangePageClient
      owner={owner}
      repoName={repo}
      change={change}
      bookmarks={bookmarks}
      currentBookmark={currentBookmark}
      user={userData}
      diffContents={diffContents}
    />
  );
}

export default function ChangePage({ params }: PageProps) {
  return (
    <Suspense fallback={<ChangePageSkeleton />}>
      <ChangePageContent params={params} />
    </Suspense>
  );
}

function ChangePageSkeleton() {
  return (
    <div className="flex h-screen">
      <div className="w-52 animate-pulse border-r bg-muted/20" />
      <div className="flex-1 animate-pulse bg-muted/10" />
    </div>
  );
}
