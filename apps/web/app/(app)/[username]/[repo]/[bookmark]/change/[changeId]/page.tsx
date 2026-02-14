import { Effect } from "effect";
import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { ChangePageClient } from "@/components/change/change-page-client";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { query } from "@/lib/api/runner";
import { getCurrentUser } from "@/lib/auth";
import {
  getChange,
  getChangeDiff,
  listBookmarks,
} from "@/lib/dal/repos/change";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

interface UserWithAvatar {
  avatar_urls?: { [key: string]: string };
  first_name?: string;
  last_name?: string;
  username?: string;
  id?: string;
}

function unwrapUserResponse(response: unknown): UserWithAvatar | null {
  if (!response) return null;
  const data = response as { data?: UserWithAvatar } | UserWithAvatar;
  if ("data" in data && data.data) {
    return data.data;
  }
  return data as UserWithAvatar;
}

const fetchUserWithAvatar = (userId: string) =>
  query((client) =>
    client.GET("/users/{id}", { params: { path: { id: userId } } }),
  ).pipe(
    Effect.map(unwrapUserResponse),
    Effect.catchAll(() => Effect.succeed(null)),
  );

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    bookmark: string;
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
  const { username, repo, bookmark: bookmarkSlug, changeId } = await params;
  const decodedBookmarkSlug = decodeURIComponent(bookmarkSlug);

  let rateLimitError: RateLimitError | null = null;

  const repository = await Effect.runPromise(
    getRepositoryBySlug(username, repo).pipe(
      Effect.catchTag("ApiError", (e) => {
        if (e.status === 404) {
          notFound();
        }
        const rateLimit = extractRateLimitError(e);
        if (rateLimit) rateLimitError = rateLimit;
        return Effect.fail(e);
      }),
    ),
  );

  const user = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  const repositoryId = repository.id ?? "";

  const [change, bookmarks, diffContents] = await Effect.runPromise(
    Effect.all(
      [
        getChange(repositoryId, changeId).pipe(
          Effect.catchTag("ApiError", (e) => {
            if (e.status === 404) {
              notFound();
            }
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.fail(e);
          }),
        ),
        listBookmarks(repositoryId).pipe(
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed([]);
          }),
        ),
        getChangeDiff(repositoryId, changeId).pipe(
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({});
          }),
        ),
      ] as const,
      { concurrency: "unbounded" },
    ),
  );

  const ownerUser = await Effect.runPromise(
    fetchUserWithAvatar(repository.owner_user_id ?? "").pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );
  const ownerAvatarUrl =
    ownerUser?.avatar_urls?.["512"] ?? ownerUser?.avatar_urls?.["64"];

  const userAvatarData = user?.id
    ? await Effect.runPromise(
        fetchUserWithAvatar(user.id).pipe(
          Effect.catchAll(() => Effect.succeed(null)),
        ),
      )
    : null;
  const userAvatarUrl =
    userAvatarData?.avatar_urls?.["512"] ?? userAvatarData?.avatar_urls?.["64"];

  const owner = {
    username,
    avatarUrl: ownerAvatarUrl,
  };

  const userData = user
    ? {
        id: user.id ?? "",
        username: user.username ?? "",
        avatarUrl: userAvatarUrl,
      }
    : null;

  return (
    <>
      <RateLimitToast error={rateLimitError} />
      <ChangePageClient
        owner={owner}
        repoName={repo}
        change={change}
        bookmarks={bookmarks}
        currentBookmark={decodedBookmarkSlug}
        user={userData}
        diffContents={diffContents}
      />
    </>
  );
}

export default function ChangePage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<ChangePageSkeleton />}>
        <ChangePageContent params={params} />
      </Suspense>
    </main>
  );
}

function ChangePageSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-4 h-8 w-64 animate-pulse rounded bg-muted/30" />
      <div
        className="flex overflow-hidden rounded-lg border"
        style={{ height: "min(70vh, 700px)" }}
      >
        <div className="w-64 shrink-0 animate-pulse border-r bg-muted/20" />
        <div className="flex-1 animate-pulse bg-muted/10" />
      </div>
    </div>
  );
}
