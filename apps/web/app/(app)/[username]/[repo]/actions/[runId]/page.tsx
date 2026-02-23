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
import { CloneDropdown } from "@/components/repo";
import { Skeleton } from "@/components/ui/skeleton";
import { getCloneUrl, getSshCloneUrl } from "@/lib/constants";
import { resolveRepositoryBySlug } from "@/lib/dal/cached";
import { getWorkflowRun, getRunTasks } from "@/lib/dal/repos/actions";
import { RunDetailClient } from "./run-detail-client";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    runId: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo } = await params;
  return {
    title: `Workflow Run · ${username}/${repo}`,
  };
}

async function RunDetailContent({ params }: PageProps) {
  await connection();
  const { username, repo, runId } = await params;

  const { data: repository, error: repoError } = await resolveRepositoryBySlug(
    username,
    repo,
  );

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const [runResult, tasksResult] = await Effect.runPromise(
    Effect.all(
      [
        getWorkflowRun(runId).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) =>
            Effect.succeed({ data: null, error: String(e) }),
          ),
        ),
        getRunTasks(runId).pipe(
          Effect.map((data) => ({ data, error: null })),
          Effect.catchAll((e) =>
            Effect.succeed({ data: null, error: String(e) }),
          ),
        ),
      ] as const,
      { concurrency: "unbounded" },
    ),
  );

  const runRaw = runResult.data;
  const run =
    runRaw && typeof runRaw === "object" && "data" in runRaw
      ? (runRaw as unknown as { data: unknown }).data
      : runRaw;

  if (!run || typeof run !== "object") {
    notFound();
  }

  const tasksRaw = tasksResult.data;
  const tasksUnwrapped =
    tasksRaw && typeof tasksRaw === "object" && "data" in tasksRaw
      ? (tasksRaw as { data: unknown }).data
      : tasksRaw;
  const tasks = Array.isArray(tasksUnwrapped) ? tasksUnwrapped : [];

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
      <RunDetailClient
        run={run as Record<string, unknown>}
        tasks={tasks}
        owner={username}
        repo={repo}
      />
    </div>
  );
}

function RunDetailSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-6 space-y-3">
        <Skeleton className="h-8 w-72" />
        <Skeleton className="h-4 w-48" />
      </div>
      <div className="mb-6 flex gap-4">
        <Skeleton className="h-12 w-32 rounded-lg" />
        <Skeleton className="h-12 w-32 rounded-lg" />
        <Skeleton className="h-12 w-32 rounded-lg" />
      </div>
      <Skeleton className="h-64 w-full rounded-lg" />
    </div>
  );
}

export default function RunDetailPage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<RunDetailSkeleton />}>
        <RunDetailContent params={params} />
      </Suspense>
    </main>
  );
}
