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
import { CloneDropdown, RepoHeader } from "@/components/repo";
import { Skeleton } from "@/components/ui/skeleton";
import { getCloneUrl, getSshCloneUrl } from "@/lib/constants";
import {
  getCachedUserByUsername,
  resolveRepositoryBySlug,
} from "@/lib/dal/cached";
import { listWorkflowRuns } from "@/lib/dal/repos/actions";
import { RunList } from "@/components/actions/run-list";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
  }>;
  searchParams: Promise<{
    status?: string;
    cursor?: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo } = await params;
  return {
    title: `Actions · ${username}/${repo}`,
  };
}

async function ActionsContent({ params, searchParams }: PageProps) {
  await connection();
  const { username, repo } = await params;
  const search = await searchParams;

  const { data: repository, error: repoError } = await resolveRepositoryBySlug(
    username,
    repo,
  );

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const [runsResult, ownerUser] = await Effect.runPromise(
    Effect.all(
      [
        listWorkflowRuns(repository.id, {
          status: search.status,
          cursor: search.cursor,
        }).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) =>
            Effect.succeed({ data: null, error: String(e) }),
          ),
        ),
        Effect.promise(() => getCachedUserByUsername(username)),
      ] as const,
      { concurrency: "unbounded" },
    ),
  );

  const runsRaw = runsResult.data;
  const unwrapped =
    runsRaw && typeof runsRaw === "object" && "data" in runsRaw
      ? (runsRaw as { data: unknown }).data
      : runsRaw;
  const runs = Array.isArray(unwrapped) ? unwrapped : [];

  const ownerData = ownerUser.data ?? undefined;
  const cloneUrl = getCloneUrl(username, repo);
  const sshUrl = getSshCloneUrl(username, repo);

  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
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
      <header className="mb-6 flex items-start justify-between gap-4">
        <RepoHeader
          owner={username}
          name={repo}
          description={repository.description ?? undefined}
          visibility={repository.visibility ?? "public"}
          ownerData={ownerData}
        />
      </header>

      <div>
        <h2 className="mb-4 text-lg font-semibold text-neutral-900 dark:text-neutral-100">
          Workflow runs
        </h2>
        <div className="overflow-hidden rounded-lg border border-neutral-200 dark:border-neutral-800">
          <RunList runs={runs} owner={username} repo={repo} />
        </div>
      </div>
    </div>
  );
}

function ActionsSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-6 space-y-2">
        <Skeleton className="h-7 w-48" />
        <Skeleton className="h-4 w-64" />
      </div>
      <Skeleton className="mb-4 h-6 w-32" />
      <div className="overflow-hidden rounded-lg border">
        <div className="divide-y">
          <div className="h-16 animate-pulse bg-muted/10" />
          <div className="h-16 animate-pulse bg-muted/10" />
          <div className="h-16 animate-pulse bg-muted/10" />
        </div>
      </div>
    </div>
  );
}

export default function ActionsPage({ params, searchParams }: PageProps) {
  return (
    <main>
      <Suspense fallback={<ActionsSkeleton />}>
        <ActionsContent params={params} searchParams={searchParams} />
      </Suspense>
    </main>
  );
}
