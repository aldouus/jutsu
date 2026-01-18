import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound, redirect } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { listBookmarks } from "@/lib/dal/repos/change";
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

async function ChangeRedirect({ params }: PageProps) {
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

  const bookmarks = await Effect.runPromise(
    listBookmarks(repository.id ?? "").pipe(
      Effect.catchAll(() => Effect.succeed([])),
    ),
  );

  const defaultBookmark = bookmarks[0];
  if (!defaultBookmark) {
    notFound();
  }

  const slug = encodeURIComponent(defaultBookmark.name.replace(/\s+/g, "-"));
  redirect(`/${username}/${repo}/${slug}/change/${changeId}`);
}

function ChangePageSkeleton() {
  return (
    <div className="flex h-screen">
      <div className="w-52 animate-pulse border-r bg-muted/20" />
      <div className="flex-1 animate-pulse bg-muted/10" />
    </div>
  );
}

export default function ChangePage({ params }: PageProps) {
  return (
    <Suspense fallback={<ChangePageSkeleton />}>
      {/* @ts-expect-error Async Server Component */}
      <ChangeRedirect params={params} />
    </Suspense>
  );
}
