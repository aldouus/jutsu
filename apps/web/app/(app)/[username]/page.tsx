import { Effect } from "effect";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { getUserByUsername } from "@/lib/dal/accounts/user";
import { listPublicRepositoriesByOwner } from "@/lib/dal/repos/repository";

async function ProfileContent({
  params,
}: {
  params: Promise<{ username: string }>;
}) {
  await connection();
  const { username } = await params;

  const user = await Effect.runPromise(
    getUserByUsername(username).pipe(
      Effect.catchTag("ApiError", (e) => {
        if (e.status === 404) {
          notFound();
        }
        return Effect.fail(e);
      }),
    ),
  );

  const reposResult = await Effect.runPromise(
    listPublicRepositoriesByOwner(username).pipe(
      Effect.map((repos) => ({ repos, error: null })),
      Effect.catchAll((e) => Effect.succeed({ repos: [], error: String(e) })),
    ),
  );
  const { repos, error: reposError } = reposResult;

  return (
    <div className="mx-auto max-w-4xl px-6 py-8">
      <header className="mb-8">
        <h1 className="text-2xl font-semibold">{username}</h1>
        {user.first_name && (
          <p className="mt-1 text-muted-foreground">
            {user.first_name} {user.last_name}
          </p>
        )}
      </header>

      <section>
        <h2 className="mb-4 text-lg font-medium">Repositories</h2>
        {reposError ? (
          <p className="text-sm text-destructive">Error: {reposError}</p>
        ) : repos.length === 0 ? (
          <p className="text-sm text-muted-foreground">No repositories yet</p>
        ) : (
          <ul className="space-y-2">
            {repos.map((repo) => (
              <li key={repo.id}>
                <Link
                  href={`/${repo.url}`}
                  className="group flex items-baseline gap-3 rounded-md border px-4 py-3 transition-colors hover:bg-muted/50"
                >
                  <span className="font-medium text-primary">{repo.name}</span>
                  {repo.description && (
                    <span className="truncate text-sm text-muted-foreground">
                      {repo.description}
                    </span>
                  )}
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
      <div className="mb-8">
        <div className="h-8 w-32 animate-pulse rounded bg-muted" />
        <div className="mt-2 h-5 w-48 animate-pulse rounded bg-muted" />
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
