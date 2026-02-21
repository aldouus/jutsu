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
import { getCachedCurrentUserWithAvatar } from "@/lib/dal/cached";
import { getIssue } from "@/lib/dal/repos/issue";
import { IssueDetailClient } from "./issue-detail-client";

interface PageProps {
  params: Promise<{
    username: string;
    repo: string;
    issueId: string;
  }>;
}

export async function generateMetadata({
  params,
}: PageProps): Promise<Metadata> {
  const { username, repo, issueId } = await params;
  const issue = await Effect.runPromise(
    getIssue(issueId).pipe(Effect.catchAll(() => Effect.succeed(null))),
  );
  return {
    title: issue?.title
      ? `${issue.title} · ${username}/${repo}`
      : `Issue · ${username}/${repo}`,
  };
}

async function IssueContent({ params }: PageProps) {
  await connection();
  const { username, repo, issueId } = await params;

  const [issue, currentUser] = await Promise.all([
    Effect.runPromise(
      getIssue(issueId).pipe(
        Effect.catchTag("ApiError", (e) => {
          if (e.status === 404) notFound();
          return Effect.fail(e);
        }),
      ),
    ),
    getCachedCurrentUserWithAvatar(),
  ]);

  if (!issue) notFound();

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
      <IssueDetailClient
        owner={username}
        repo={repo}
        issue={{
          id: issue.id ?? "",
          title: issue.title ?? "",
          status: (issue.status ?? "open") as "open" | "closed",
          authorId: issue.author_id ?? undefined,
          closedAt: issue.closed_at ?? undefined,
          insertedAt: issue.inserted_at ?? new Date().toISOString(),
          updatedAt: issue.updated_at ?? new Date().toISOString(),
          viewerPermissions: issue.viewer_permissions,
        }}
        isLoggedIn={!!currentUser}
      />
    </div>
  );
}

function IssueSkeleton() {
  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <Skeleton className="mb-2 h-8 w-96" />
      <Skeleton className="mb-6 h-5 w-32" />
      <Skeleton className="h-24 w-full rounded-lg" />
    </div>
  );
}

export default function IssuePage({ params }: PageProps) {
  return (
    <main>
      <Suspense fallback={<IssueSkeleton />}>
        <IssueContent params={params} />
      </Suspense>
    </main>
  );
}
