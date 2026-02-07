import { Effect } from "effect";
import {
  AlertCircleIcon,
  CheckCircle2Icon,
  CircleDotIcon,
  PlusIcon,
} from "lucide-react";
import Link from "next/link";
import { notFound } from "next/navigation";
import { connection } from "next/server";
import { Suspense } from "react";
import { SetBottomBar } from "@/components/layout";
import { CloneDropdown, RepoHeader } from "@/components/repo";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Skeleton } from "@/components/ui/skeleton";
import { type RateLimitError, extractRateLimitError } from "@/lib/api/client";
import { RateLimitToast } from "@/components/ui/rate-limit-toast";
import {
  getCachedCurrentUserWithAvatar,
  getCachedRepositoryBySlug,
} from "@/lib/dal/cached";
import { listIssues } from "@/lib/dal/repos/issue";
import { formatRelativeTime } from "@/lib/utils";
import { IssuesListClient } from "./issues-list-client";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
  }>;
}

async function IssuesContent({ params }: PageProps) {
  await connection();
  const { username, repo } = await params;

  const { data: repository, error: repoError } =
    await getCachedRepositoryBySlug(username, repo);

  if (!repository || repoError || !repository.id) {
    notFound();
  }

  const repositoryId = repository.id;
  let rateLimitError: RateLimitError | null = null;

  const [issuesResult, currentUser] = await Promise.all([
    Effect.runPromise(
      listIssues(repositoryId).pipe(
        Effect.map((data) => ({ data, error: null })),
        Effect.catchAll((e) => {
          const rateLimit = extractRateLimitError(e);
          if (rateLimit) rateLimitError = rateLimit;
          return Effect.succeed({
            data: [] as unknown[],
            error: String(e),
          });
        }),
      ),
    ),
    getCachedCurrentUserWithAvatar(),
  ]);

  const issuesRaw = issuesResult.data;
  const unwrapped =
    issuesRaw && typeof issuesRaw === "object" && "data" in issuesRaw
      ? (issuesRaw as { data: unknown }).data
      : issuesRaw;
  const issuesArray = Array.isArray(unwrapped) ? unwrapped : [];

  type ApiIssue = {
    id?: string;
    title?: string;
    status?: string;
    author_id?: string;
    closed_at?: string;
    inserted_at?: string;
    updated_at?: string;
    viewer_permissions?: {
      can_edit?: boolean;
      can_close?: boolean;
      can_reopen?: boolean;
      can_delete?: boolean;
    };
  };

  const issues = issuesArray.map((issue: ApiIssue) => ({
    id: issue.id ?? "",
    title: issue.title ?? "",
    status: (issue.status ?? "open") as "open" | "closed",
    authorId: issue.author_id,
    closedAt: issue.closed_at,
    insertedAt: issue.inserted_at ?? new Date().toISOString(),
    updatedAt: issue.updated_at ?? new Date().toISOString(),
    viewerPermissions: issue.viewer_permissions,
  }));

  const cloneUrl = `http://jutsu.local/${username}/${repo}.git`;
  const isLoggedIn = !!currentUser;

  return (
    <div className="mx-auto max-w-5xl px-6 py-8">
      <RateLimitToast error={rateLimitError} />
      <SetBottomBar center={<CloneDropdown cloneUrl={cloneUrl} />} />
      <header className="mb-6 flex items-start justify-between gap-4">
        <RepoHeader
          owner={username}
          name={repo}
          description={repository.description ?? undefined}
          visibility={repository.visibility ?? "public"}
        />
      </header>

      <IssuesListClient
        owner={username}
        repo={repo}
        repositoryId={repositoryId}
        issues={issues}
        canCreate={isLoggedIn}
      />
    </div>
  );
}

function IssuesSkeleton() {
  return (
    <div className="mx-auto max-w-5xl px-6 py-8">
      <div className="mb-6 space-y-2">
        <Skeleton className="h-7 w-48" />
        <Skeleton className="h-4 w-64" />
      </div>
      <div className="overflow-hidden rounded-lg border">
        <div className="h-10 animate-pulse border-b bg-muted/30" />
        <div className="divide-y">
          <div className="h-14 animate-pulse bg-muted/10" />
          <div className="h-14 animate-pulse bg-muted/10" />
          <div className="h-14 animate-pulse bg-muted/10" />
        </div>
      </div>
    </div>
  );
}

export default function IssuesPage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<IssuesSkeleton />}>
        <IssuesContent params={params} />
      </Suspense>
    </main>
  );
}
