import { Effect } from "effect";
import type { Metadata } from "next";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import {
  ContributionGraph,
  ContributionGraphSkeleton,
} from "@/components/contribution-graph";
import {
  BackButton,
  HomeButton,
  SetBottomBar,
  SettingsButton,
} from "@/components/layout";
import { AuthButtons } from "@/components/layout/bottom-bar/items";
import { NewRepoButton } from "@/components/layout/bottom-bar/new-repo-button";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { Frame } from "@/components/ui/frame";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import { extractRateLimitError, type RateLimitError } from "@/lib/api/client";
import { getCurrentUser } from "@/lib/auth";
import { getUserContributions } from "@/lib/dal/accounts/contributions";
import { getUserByUsername } from "@/lib/dal/accounts/user";
import { listRepositoriesByOwner } from "@/lib/dal/repos/repository";

export async function generateMetadata({
  params,
}: {
  params: Promise<{ username: string }>;
}): Promise<Metadata> {
  const { username } = await params;
  const user = await Effect.runPromise(
    getUserByUsername(username).pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );
  const fullName =
    user?.first_name || user?.last_name
      ? `${user.first_name ?? ""} ${user.last_name ?? ""}`.trim()
      : null;
  return {
    title: fullName ?? username,
    description: `${fullName ?? username}'s repositories on Jutsu`,
  };
}

async function ContributionSection({ username }: { username: string }) {
  const contributions = await Effect.runPromise(
    getUserContributions(username).pipe(
      Effect.catchAll(() => Effect.succeed(null)),
    ),
  );

  if (!contributions) return null;

  return (
    <section>
      <ContributionGraph
        contributions={contributions.contributions}
        total={contributions.total}
        startDate={contributions.start_date}
        endDate={contributions.end_date}
      />
    </section>
  );
}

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
        const rateLimit = extractRateLimitError(e);
        if (rateLimit) rateLimitError = rateLimit;
        if (e.status === 404) {
          return Effect.succeed(null);
        }
        return Effect.succeed(null);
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
        listRepositoriesByOwner(username).pipe(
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
    <div className="mx-auto max-w-4xl px-4 py-6 md:px-6 md:py-8">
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
          <>
            {isOwnProfile ? <SettingsButton /> : null}
            <AuthButtons />
          </>
        }
      />
      <header className="mb-6 flex items-start gap-4 md:mb-8 md:gap-6">
        <Frame>
          <Avatar className="size-16 rounded-xl md:size-24">
            {avatarUrl ? <AvatarImage src={avatarUrl} alt={username} /> : null}
            <AvatarFallback className="text-xl md:text-2xl">
              {initials.toUpperCase()}
            </AvatarFallback>
          </Avatar>
        </Frame>
        <div className="flex-1">
          <h1 className="font-semibold text-xl md:text-2xl">
            {fullName ?? username}
          </h1>
          {fullName && <p>{username}</p>}
        </div>
      </header>

      <Suspense fallback={<ContributionGraphSkeleton />}>
        <ContributionSection username={username} />
      </Suspense>

      <section className="mt-8">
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
                  className="group flex items-baseline gap-3 rounded-xl border px-4 py-3 transition-colors hover:bg-muted/50"
                >
                  <span className="font-medium text-primary">{repo.name}</span>
                  {repo.description ? (
                    <span className="truncate text-muted-foreground text-sm">
                      {repo.description}
                    </span>
                  ) : null}
                  <Badge className="ml-auto" variant="secondary">
                    {repo.visibility}
                  </Badge>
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
    <div className="mx-auto max-w-4xl px-4 py-6 md:px-6 md:py-8">
      <div className="mb-6 flex items-start gap-4 md:mb-8 md:gap-6">
        <div className="size-16 animate-pulse rounded-full bg-muted md:size-24" />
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
