import { Effect } from "effect";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { BackButton, HomeButton, SetBottomBar } from "@/components/layout";
import { NewRepoButton } from "@/components/layout/bottom-bar/new-repo-button";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Button } from "@/components/ui/button";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { getCurrentUser } from "@/lib/auth";
import { getUserByUsername } from "@/lib/dal/accounts/user";
import { listPublicRepositoriesByOwner } from "@/lib/dal/repos/repository";

async function ProfileContent({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  await connection();
  const { username } = await params;

  let rateLimitError: RateLimitError | null = null;

  const currentUserPromise = Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  const user = await Effect.runPromise(
    getUserByUsername(username).pipe(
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

  if (!user) {
    notFound();
  }

  type Repo = {
    id?: string;
    name?: string;
    description?: string;
    url?: string;
    visibility?: "public" | "private";
  };

  const [currentUser, reposResult] = await Effect.runPromise(
    Effect.all(
      [
        Effect.promise(() => currentUserPromise),
        listPublicRepositoriesByOwner(username).pipe(
          Effect.map((repos) => ({
            repos,
            error: null as string | null,
          })),
          Effect.catchAll((e) => {
            const rateLimit = extractRateLimitError(e);
            if (rateLimit) rateLimitError = rateLimit;
            return Effect.succeed({
              repos: [] as Repo[],
              error: String(e),
            });
          }),
        ),
      ] as const,
      { concurrency: "unbounded" },
    ),
  );

  const { repos, error: reposError } = reposResult;
  const isOwnProfile = currentUser?.username === username;
  const avatarUrl = user.avatar_urls?.["512"] ?? user.avatar_urls?.["64"];
  const fullName =
    user.first_name || user.last_name
      ? `${user.first_name ?? ""} ${user.last_name ?? ""}`.trim()
      : null;
  const initials =
    (user.first_name?.[0] ?? "") + (user.last_name?.[0] ?? username[0] ?? "");

  return (
    <div className="mx-auto max-w-4xl px-6 py-8">
      <RateLimitToast error={rateLimitError} />
      <SetBottomBar
        left={
          <>
            <HomeButton />
            <BackButton />
            {isOwnProfile ? <NewRepoButton /> : null}
          </>
        }
        right={
          isOwnProfile ? (
            <Button
              variant="ghost"
              size="sm"
              render={<Link href="/settings/profile" />}
            >
              Settings
            </Button>
          ) : null
        }
      />
      <header className="mb-8 flex items-start gap-6">
        <Avatar className="size-24">
          {avatarUrl ? <AvatarImage src={avatarUrl} alt={username} /> : null}
          <AvatarFallback className="text-2xl">
            {initials.toUpperCase()}
          </AvatarFallback>
        </Avatar>
        <div className="flex-1">
          <h1 className="font-semibold text-2xl">{username}</h1>
          {fullName ? (
            <p className="mt-1 text-muted-foreground">{fullName}</p>
          ) : null}
        </div>
      </header>

      <section>
        <div className="mb-4 flex items-center justify-between">
          <h2 className="font-medium text-lg">Repositories</h2>
        </div>
        {reposError ? (
          <p className="text-destructive text-sm">Error: {reposError}</p>
        ) : repos.length === 0 ? (
          <p className="text-muted-foreground text-sm">
            {isOwnProfile
              ? "You don't have any repositories yet. Create one to get started."
              : "No repositories yet"}
          </p>
        ) : (
          <ul className="space-y-2">
            {repos.map((repo: Repo) => (
              <li key={repo.id}>
                <Link
                  href={`/${repo.url}`}
                  className="group flex items-baseline gap-3 rounded-md border px-4 py-3 transition-colors hover:bg-muted/50"
                >
                  <span className="font-medium text-primary">{repo.name}</span>
                  {repo.description ? (
                    <span className="truncate text-muted-foreground text-sm">
                      {repo.description}
                    </span>
                  ) : null}
                  <span className="ml-auto shrink-0 rounded-full bg-muted px-2 py-0.5 text-xs">
                    {repo.visibility}
                  </span>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </section>
    </div>
  );
}

function ProfileSkeleton() {
  return (
    <div className="mx-auto max-w-4xl px-6 py-8">
      <div className="mb-8 flex items-start gap-6">
        <div className="size-24 animate-pulse rounded-full bg-muted" />
        <div className="flex-1">
          <div className="h-8 w-32 animate-pulse rounded bg-muted" />
          <div className="mt-2 h-5 w-48 animate-pulse rounded bg-muted" />
        </div>
      </div>
      <div className="mb-4 flex items-center justify-between">
        <div className="h-6 w-28 animate-pulse rounded bg-muted" />
      </div>
      <div className="space-y-2">
        <div className="h-14 animate-pulse rounded-md border bg-muted/30" />
        <div className="h-14 animate-pulse rounded-md border bg-muted/30" />
      </div>
    </div>
  );
}

export default function Page({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  return (
    <main>
      <Suspense fallback={<ProfileSkeleton />}>
        <ProfileContent params={params} />
      </Suspense>
    </main>
  );
}
