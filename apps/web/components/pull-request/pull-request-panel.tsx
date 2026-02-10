"use client";

import {
  ChevronDownIcon,
  FileIcon,
  GitCommitIcon,
  GitMergeIcon,
} from "lucide-react";
import { useState, useTransition } from "react";
import { Button } from "@/components/ui/button";
import {
  Menu,
  MenuGroup,
  MenuGroupLabel,
  MenuPopup,
  MenuRadioGroup,
  MenuRadioItem,
  MenuSeparator,
  MenuTrigger,
} from "@/components/ui/menu";
import { toastManager } from "@/components/ui/toast";
import type { ChangedFile } from "@/lib/types/change";
import type { PullRequest, PullRequestCommit } from "@/lib/types/pull-request";
import type { MergePullRequestContext } from "./actions";

type MergeStrategy = "merge" | "rebase" | "squash";

const MERGE_STRATEGIES: {
  value: MergeStrategy;
  label: string;
  description: string;
}[] = [
  {
    value: "rebase",
    label: "Rebase",
    description: "Replays commits linearly",
  },
  { value: "merge", label: "Merge", description: "Creates a merge commit" },
  {
    value: "squash",
    label: "Squash",
    description: "Combines into one commit",
  },
];

interface PullRequestPanelProps {
  owner: { username: string; avatarUrl?: string };
  repoName: string;
  pullRequest: PullRequest;
  files: ChangedFile[];
  commits: PullRequestCommit[];
  selectedFile?: string;
  onSelectFile: (path: string) => void;
  canMerge: boolean;
  onMerge?: (
    pullRequestId: string,
    strategy: MergeStrategy,
    context?: MergePullRequestContext,
  ) => Promise<{ success: boolean; error?: string }>;
}

const statusColors: Record<string, string> = {
  added: "text-success",
  modified: "text-warning",
  deleted: "text-destructive",
};

const statusLabels: Record<string, string> = {
  added: "A",
  modified: "M",
  deleted: "D",
};

export function PullRequestPanel({
  owner,
  repoName,
  pullRequest,
  files,
  commits,
  selectedFile,
  onSelectFile,
  canMerge,
  onMerge,
}: PullRequestPanelProps) {
  const [strategy, setStrategy] = useState<MergeStrategy>("rebase");
  const [isPending, startTransition] = useTransition();

  const handleMerge = () => {
    const prNumber = pullRequest.number;
    if (!onMerge || prNumber == null) return;
    startTransition(async () => {
      const result = await onMerge(pullRequest.id, strategy, {
        username: owner.username,
        repo: repoName,
        prNumber,
      });
      if (result.error) {
        toastManager.add({ title: result.error, type: "error" });
      }
    });
  };

  const isMerged = pullRequest.status === "merged";
  const isClosed = pullRequest.status === "closed";
  const canPerformMerge = canMerge && !isMerged && !isClosed;

  return (
    <div className="flex h-full flex-col">
      {/* Header row */}
      <div className="flex items-center justify-between border-b px-3 py-2">
        <div className="flex items-center gap-2">
          <StatusBadge status={pullRequest.status} />
          <span className="truncate font-medium text-sm">
            {pullRequest.title}
          </span>
          {pullRequest.number != null && (
            <span className="text-muted-foreground text-xs">
              #{pullRequest.number}
            </span>
          )}
        </div>
        {canPerformMerge && (
          <div className="flex items-center gap-1">
            <Button size="sm" onClick={handleMerge} disabled={isPending}>
              <GitMergeIcon className="size-3.5" />
              <span>{isPending ? "Merging..." : "Merge"}</span>
            </Button>
            <Menu>
              <MenuTrigger
                render={
                  <Button size="icon-sm" variant="outline" disabled={isPending}>
                    <ChevronDownIcon className="size-3.5" />
                  </Button>
                }
              />
              <MenuPopup side="top" align="end">
                <MenuGroup>
                  <MenuGroupLabel>Merge Strategy</MenuGroupLabel>
                  <MenuSeparator />
                  <MenuRadioGroup
                    value={strategy}
                    onValueChange={(v) => setStrategy(v as MergeStrategy)}
                  >
                    {MERGE_STRATEGIES.map((s) => (
                      <MenuRadioItem key={s.value} value={s.value}>
                        <div className="flex flex-col">
                          <span>{s.label}</span>
                          <span className="text-[10px] text-muted-foreground">
                            {s.description}
                          </span>
                        </div>
                      </MenuRadioItem>
                    ))}
                  </MenuRadioGroup>
                </MenuGroup>
              </MenuPopup>
            </Menu>
          </div>
        )}
      </div>

      {/* Content: commits and files side by side */}
      <div className="flex min-h-0 flex-1">
        {/* Commits section */}
        <div className="w-64 shrink-0 overflow-auto border-r">
          <div className="flex items-center gap-1 px-3 py-1.5 text-[10px] text-muted-foreground uppercase tracking-wide">
            <GitCommitIcon className="size-3" />
            Changes ({commits.length})
          </div>
          <div className="space-y-0.5 px-1">
            {commits.map((commit) => (
              <div key={commit.sha} className="rounded px-2 py-1.5 text-xs">
                <div className="truncate">{commit.message}</div>
                <div className="flex items-center gap-2 text-[10px] text-muted-foreground">
                  <code className="font-mono">{commit.sha.slice(0, 7)}</code>
                  <span>{commit.authorName}</span>
                </div>
              </div>
            ))}
            {commits.length === 0 && (
              <div className="px-2 py-1.5 text-[10px] text-muted-foreground">
                No commits available
              </div>
            )}
          </div>
        </div>

        {/* Files section */}
        <div className="min-w-0 flex-1 overflow-auto">
          <div className="flex items-center gap-1 px-3 py-1.5 text-[10px] text-muted-foreground uppercase tracking-wide">
            <FileIcon className="size-3" />
            Files ({files.length})
          </div>
          <div className="space-y-0.5 px-1">
            {files.map((file) => {
              const fileName = file.path.split("/").pop() ?? file.path;
              const dirPath = file.path.includes("/")
                ? file.path.substring(0, file.path.lastIndexOf("/"))
                : null;
              const isSelected = selectedFile === file.path;

              return (
                <button
                  key={file.path}
                  type="button"
                  onClick={() => onSelectFile(file.path)}
                  className={`flex w-full items-center gap-2 rounded px-2 py-1.5 text-left transition-colors ${
                    isSelected
                      ? "bg-accent text-accent-foreground"
                      : "hover:bg-muted/50"
                  }`}
                >
                  <span
                    className={`shrink-0 font-mono text-[10px] ${statusColors[file.status]}`}
                  >
                    {statusLabels[file.status]}
                  </span>
                  <div className="flex min-w-0 flex-col">
                    <span className="truncate text-xs">{fileName}</span>
                    {dirPath && (
                      <span className="truncate text-[10px] text-muted-foreground">
                        {dirPath}
                      </span>
                    )}
                  </div>
                </button>
              );
            })}
          </div>
        </div>
      </div>
    </div>
  );
}

function StatusBadge({ status }: { status: PullRequest["status"] }) {
  const colors = {
    open: "bg-success/20 text-success",
    closed: "bg-muted text-muted-foreground",
    merged: "bg-purple-500/20 text-purple-500",
  };

  return (
    <span
      className={`rounded-full px-1.5 py-0.5 font-medium text-[10px] ${colors[status]}`}
    >
      {status}
    </span>
  );
}
