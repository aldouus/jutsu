import { Effect } from "effect";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { listChanges } from "@/lib/dal/repos/change";
import { getRepositoryBySlug } from "@/lib/dal/repos/repository";

async function RepoContent({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  await connection();
  const { username, repo } = await params;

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

  const changesResult = await Effect.runPromise(
    listChanges(repository.id ?? "").pipe(
      Effect.map((changes) => ({ changes, error: null })),
      Effect.catchAll((e) => Effect.succeed({ changes: [], error: String(e) })),
    ),
  );
  const { changes, error: changesError } = changesResult;

  return (
    <div className="mx-auto max-w-4xl px-6 py-8">
      <header className="mb-8">
        <h1 className="text-2xl font-semibold">
          <span className="text-muted-foreground">{username}/</span>
          {repo}
        </h1>
        {repository.description && (
          <p className="mt-2 text-muted-foreground">{repository.description}</p>
        )}
      </header>

      <section>
        <h2 className="mb-4 text-lg font-medium">Changes</h2>
        {changesError ? (
          <p className="text-sm text-destructive">Error: {changesError}</p>
        ) : changes.length === 0 ? (
          <p className="text-sm text-muted-foreground">No changes yet</p>
        ) : (
          <ul className="space-y-2">
            {changes.map((change) => (
              <li key={change.changeId}>
                <Link
                  href={`/${username}/${repo}/change/${change.changeId}`}
                  className="group flex items-baseline gap-3 rounded-md border px-4 py-3 transition-colors hover:bg-muted/50"
                >
                  <code className="shrink-0 font-mono text-sm text-primary">
                    {change.changeId.slice(0, 8)}
                  </code>
                  <span className="truncate text-sm">
                    {change.description.split("\n")[0] || "No description"}
                  </span>
                  <span className="ml-auto shrink-0 text-xs text-muted-foreground">
                    {new Date(change.timestamp).toLocaleDateString()}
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

function RepoSkeleton() {
  return (
    <div className="mx-auto max-w-4xl px-6 py-8">
      <div className="mb-8">
        <div className="h-8 w-48 animate-pulse rounded bg-muted" />
      </div>
      <div className="space-y-2">
        <div className="h-14 animate-pulse rounded-md border bg-muted/30" />
        <div className="h-14 animate-pulse rounded-md border bg-muted/30" />
        <div className="h-14 animate-pulse rounded-md border bg-muted/30" />
      </div>
    </div>
  );
}

export default function Page({
  params,
}: {
  params: Promise<{ username: string; repo: string }>;
}) {
  return (
    <main>
      <Suspense fallback={<RepoSkeleton />}>
        <RepoContent params={params} />
      </Suspense>
    </main>
  );
}
