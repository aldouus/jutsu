"use client";

import { CircleXIcon, GitMergeIcon, GitPullRequestIcon } from "lucide-react";
import Link from "next/link";
import { useNewPullRequestPanel } from "@/components/pull-request/new-pull-request-panel";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import type { Bookmark } from "@/lib/types/change";
import { formatRelativeTime } from "@/lib/utils";

export interface PullRequestListItem {
  id: string;
  number?: number;
  title: string;
  status: "open" | "closed" | "merged";
  authorUsername?: string;
  sourceBookmarkName?: string;
  targetBookmarkName?: string;
  insertedAt: string;
  updatedAt: string;
}

interface PullRequestListProps {
  owner: string;
  repo: string;
  repositoryId: string;
  bookmarks: Bookmark[];
  pullRequests: PullRequestListItem[];
  canCreatePullRequest?: boolean;
  onCreatePullRequest: (input: {
    title: string;
    description?: string;
    repositoryId: string;
    sourceBookmarkId: string;
    targetBookmarkId: string;
  }) => Promise<{ id?: string; error?: string }>;
}

function StatusIcon({ status }: { status: PullRequestListItem["status"] }) {
  switch (status) {
    case "open":
      return <GitPullRequestIcon className="size-4 text-green-500" />;
    case "merged":
      return <GitMergeIcon className="size-4 text-purple-500" />;
    case "closed":
      return <CircleXIcon className="size-4 text-red-500" />;
  }
}

function StatusBadge({ status }: { status: PullRequestListItem["status"] }) {
  const variants = {
    open: "bg-green-500/10 text-green-600 dark:text-green-400",
    merged: "bg-purple-500/10 text-purple-600 dark:text-purple-400",
    closed: "bg-red-500/10 text-red-600 dark:text-red-400",
  };

  return (
    <Badge className={variants[status]} variant="outline">
      {status.charAt(0).toUpperCase() + status.slice(1)}
    </Badge>
  );
}

export function PullRequestList({
  owner,
  repo,
  repositoryId,
  bookmarks,
  pullRequests,
  canCreatePullRequest = false,
  onCreatePullRequest,
}: PullRequestListProps) {
  const { open: openNewPRPanel } = useNewPullRequestPanel({
    repositoryId,
    bookmarks,
    owner,
    repo,
    onSubmit: onCreatePullRequest,
  });

  const hasEnoughBookmarks = bookmarks.length >= 2;
  const canCreate = canCreatePullRequest && hasEnoughBookmarks;

  if (pullRequests.length === 0) {
    return (
      <div className="rounded-lg border p-8 text-center">
        <GitPullRequestIcon className="mx-auto mb-3 size-8 text-muted-foreground" />
        <p className="mb-4 text-muted-foreground">No pull requests yet</p>
        {canCreate && (
          <Button onClick={openNewPRPanel}>Create Pull Request</Button>
        )}
      </div>
    );
  }

  return (
    <div className="overflow-hidden rounded-lg border">
      <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2.5">
        <div className="flex items-center gap-2">
          <GitPullRequestIcon className="size-4" />
          <span className="font-medium text-sm">
            {pullRequests.length} Pull Request
            {pullRequests.length !== 1 ? "s" : ""}
          </span>
        </div>
        {canCreate && (
          <Button size="sm" onClick={openNewPRPanel}>
            New
          </Button>
        )}
      </div>
      <div className="divide-y">
        {pullRequests.map((pr) => (
          <Link
            key={pr.id}
            href={`/${owner}/${repo}/pulls/${pr.number ?? pr.id}`}
            className="flex items-start gap-3 px-4 py-3 transition-colors hover:bg-muted/30"
          >
            <StatusIcon status={pr.status} />
            <div className="min-w-0 flex-1">
              <div className="flex flex-wrap items-center gap-1.5 md:gap-2">
                {pr.number != null && (
                  <span className="text-muted-foreground text-sm">
                    #{pr.number}
                  </span>
                )}
                <span className="truncate font-medium text-sm">{pr.title}</span>
                <StatusBadge status={pr.status} />
              </div>
              <div className="flex flex-wrap items-center gap-1.5 md:gap-2 text-muted-foreground text-xs">
                {pr.sourceBookmarkName && pr.targetBookmarkName && (
                  <span className="truncate font-mono">
                    {pr.sourceBookmarkName} → {pr.targetBookmarkName}
                  </span>
                )}
                <span>·</span>
                <span>opened {formatRelativeTime(pr.insertedAt)}</span>
                {pr.authorUsername && (
                  <>
                    <span>·</span>
                    <span>by {pr.authorUsername}</span>
                  </>
                )}
              </div>
            </div>
          </Link>
        ))}
      </div>
    </div>
  );
}
