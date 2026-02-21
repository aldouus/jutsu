import type { Metadata } from "next";
import { Effect } from "effect";
import { BookDashed, Star } from "lucide-react";
import Link from "next/link";
import { connection } from "next/server";
import { Suspense } from "react";
import { SetBottomBar } from "@/components/layout";
import { NewRepoButton } from "@/components/layout/bottom-bar/new-repo-button";
import { ScrollForwarder } from "@/components/scroll-forwarder";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import {
  Empty,
  EmptyDescription,
  EmptyHeader,
  EmptyMedia,
  EmptyTitle,
} from "@/components/ui/empty";
import { ScrollArea } from "@/components/ui/scroll-area";
import { Skeleton } from "@/components/ui/skeleton";
import { getCurrentUser } from "@/lib/auth";
import {
  getCachedRepositories,
  getCachedUserByUsername,
} from "@/lib/dal/cached";
import { formatRelativeTime, getInitials } from "@/lib/utils";

export const metadata: Metadata = {
  title: "Explore",
  description: "Browse all public repositories on Jutsu",
};

async function RepositoryList() {
  await connection();

  const { data: repos, error } = await getCachedRepositories();

  if (error) {
    return (
      <Empty className="border">
        <EmptyHeader>
          <EmptyTitle>Unable to load repositories</EmptyTitle>
          <EmptyDescription>{error}</EmptyDescription>
        </EmptyHeader>
      </Empty>
    );
  }

  if (repos.length === 0) {
    return (
      <Empty className="border">
        <EmptyMedia variant="icon">
          <BookDashed />
        </EmptyMedia>
        <EmptyHeader>
          <EmptyTitle>No public repositories</EmptyTitle>
          <EmptyDescription>
            Public repositories will appear here once created.
          </EmptyDescription>
        </EmptyHeader>
      </Empty>
    );
  }

  const ownerUsernames = [
    ...new Set(
      repos
        .map((r) => (r.url?.includes("/") ? r.url.split("/")[0] : null))
        .filter((u): u is string => Boolean(u)),
    ),
  ];
  const owners = await Effect.runPromise(
    Effect.forEach(
      ownerUsernames,
      (username) =>
        Effect.promise(async () => {
          const { data: user } = await getCachedUserByUsername(username);
          return { username, user };
        }),
      { concurrency: "unbounded" },
    ),
  );
  const ownerMap = new Map(
    owners.map(({ username, user }) => [username, user]),
  );

  return (
    <ul className="space-y-3">
      {repos.map((repo) => {
        const ownerUsername = repo.url?.includes("/")
          ? repo.url.split("/")[0]
          : null;
        const owner = ownerUsername ? ownerMap.get(ownerUsername) : null;
        return (
          <li key={repo.id}>
            <div className="rounded-2xl border p-4 transition-colors hover:bg-muted/50">
              <div className="flex items-start gap-3">
                <Link href={ownerUsername ? `/${ownerUsername}` : "#"}>
                  <Avatar className="size-8">
                    <AvatarImage
                      src={
                        owner?.avatar_urls?.["512"] ??
                        owner?.avatar_urls?.["64"]
                      }
                      alt={owner?.username ?? ""}
                    />
                    <AvatarFallback className="text-xs">
                      {getInitials(owner?.first_name, owner?.last_name)}
                    </AvatarFallback>
                  </Avatar>
                </Link>
                <div className="min-w-0 flex-1">
                  <Link
                    href={`/${repo.url}`}
                    className="font-medium text-primary hover:underline"
                  >
                    {ownerUsername && (
                      <span className="text-muted-foreground">
                        {ownerUsername}/
                      </span>
                    )}
                    {repo.name}
                  </Link>
                  {repo.description && (
                    <p className="mt-1 line-clamp-2 text-muted-foreground text-sm">
                      {repo.description}
                    </p>
                  )}
                  <div className="mt-2 flex items-center gap-4 text-muted-foreground text-xs">
                    <span className="flex items-center gap-1">
                      <Star className="size-3" />
                      {repo.stars_count ?? 0}
                    </span>
                    {repo.updated_at && (
                      <span>Updated {formatRelativeTime(repo.updated_at)}</span>
                    )}
                  </div>
                </div>
              </div>
            </div>
          </li>
        );
      })}
    </ul>
  );
}

function RepositoryListSkeleton() {
  return (
    <div className="space-y-3">
      {Array.from({ length: 5 }).map((_, i) => (
        <div key={i} className="rounded-lg border p-4">
          <div className="flex items-start gap-3">
            <Skeleton className="size-8 rounded-full" />
            <div className="flex-1 space-y-2">
              <Skeleton className="h-5 w-40" />
              <Skeleton className="h-4 w-64" />
              <div className="flex gap-4">
                <Skeleton className="h-3 w-12" />
                <Skeleton className="h-3 w-24" />
              </div>
            </div>
          </div>
        </div>
      ))}
    </div>
  );
}

async function NewRepoButtonIfLoggedIn() {
  await connection();

  const currentUser = await Effect.runPromise(
    getCurrentUser.pipe(Effect.catchAll(() => Effect.succeed(null))),
  );

  if (!currentUser) return null;
  return <SetBottomBar left={<NewRepoButton />} />;
}

export default function Home() {
  return (
    <ScrollForwarder className="flex h-full flex-col px-4 py-6 md:px-6 md:py-8">
      <Suspense>
        <NewRepoButtonIfLoggedIn />
      </Suspense>
      <header className="mx-auto mb-6 w-full max-w-4xl shrink-0">
        <h1 className="font-semibold text-2xl">Public Repositories</h1>
        <p className="mt-1 text-muted-foreground">
          Browse all public repositories
        </p>
      </header>

      <ScrollArea className="mx-auto max-h-[calc(100vh-12rem)] w-full max-w-4xl">
        <Suspense fallback={<RepositoryListSkeleton />}>
          <RepositoryList />
        </Suspense>
      </ScrollArea>
    </ScrollForwarder>
  );
}
