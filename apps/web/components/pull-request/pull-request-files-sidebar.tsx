"use client";

import {
  ChevronDownIcon,
  FileIcon,
  GitCommitIcon,
  GitMergeIcon,
} from "lucide-react";
import { useState, useTransition } from "react";
import { toastManager } from "@/components/ui/toast";
import { RepositoryHeader } from "@/components/change/repository-header";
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
import { ScrollArea } from "@/components/ui/scroll-area";
import {
  Sidebar,
  SidebarContent,
  SidebarGroup,
  SidebarGroupContent,
  SidebarGroupLabel,
  SidebarHeader,
  SidebarInset,
  SidebarMenu,
  SidebarMenuButton,
  SidebarMenuItem,
  SidebarProvider,
  SidebarRail,
} from "@/components/ui/sidebar";
import type { ChangedFile } from "@/lib/types/change";
import type { PullRequest, PullRequestCommit } from "@/lib/types/pull-request";
import type { MergePullRequestContext } from "./actions";

interface PullRequestFilesSidebarProps {
  owner: {
    username: string;
    avatarUrl?: string;
  };
  repoName: string;
  pullRequest: PullRequest;
  files: ChangedFile[];
  commits: PullRequestCommit[];
  selectedFile?: string;
  onSelectFile: (path: string) => void;
  selectedCommit?: string | null;
  onSelectCommit?: (sha: string | null) => void;
  canMerge: boolean;
  onMerge?: (
    pullRequestId: string,
    strategy: MergeStrategy,
    context?: MergePullRequestContext,
  ) => Promise<{ success: boolean; error?: string }>;
  user?: {
    id: string;
    username: string;
    avatarUrl?: string;
  } | null;
  children?: React.ReactNode;
}

type MergeStrategy = "merge" | "rebase" | "squash";

const MERGE_STRATEGIES: {
  value: MergeStrategy;
  label: string;
  description: string;
}[] = [
  { value: "rebase", label: "Rebase", description: "Replays commits linearly" },
  { value: "merge", label: "Merge", description: "Creates a merge commit" },
  { value: "squash", label: "Squash", description: "Combines into one commit" },
];

export function PullRequestFilesSidebar({
  owner,
  repoName,
  pullRequest,
  files,
  commits,
  selectedFile,
  onSelectFile,
  selectedCommit,
  onSelectCommit,
  canMerge,
  onMerge,
  children,
}: PullRequestFilesSidebarProps) {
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
    <SidebarProvider>
      <Sidebar collapsible="offcanvas" className="border-r">
        <SidebarHeader className="border-b p-0">
          <RepositoryHeader owner={owner} repoName={repoName} />
        </SidebarHeader>

        <div className="border-b px-3 py-2">
          <div className="flex items-center gap-2">
            <span className="text-[10px] text-muted-foreground uppercase tracking-wide">
              Pull Request
              {pullRequest.number != null && ` #${pullRequest.number}`}
            </span>
            <StatusBadge status={pullRequest.status} />
          </div>
          <h2 className="mt-1 truncate font-medium text-sm">
            {pullRequest.title}
          </h2>
        </div>

        {canPerformMerge && (
          <div className="border-b p-3">
            <div className="flex items-center gap-1">
              <Button
                size="sm"
                className="flex-1"
                onClick={handleMerge}
                disabled={isPending}
              >
                <GitMergeIcon className="size-4" />
                <span>{isPending ? "Merging..." : "Merge"}</span>
              </Button>
              <Menu>
                <MenuTrigger
                  render={
                    <Button
                      size="icon-sm"
                      variant="outline"
                      disabled={isPending}
                    >
                      <ChevronDownIcon className="size-4" />
                    </Button>
                  }
                />
                <MenuPopup side="bottom" align="end">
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
          </div>
        )}

        <SidebarContent>
          <ScrollArea orientation="vertical" className="h-[calc(100vh-14rem)]">
            <SidebarGroup className="p-0">
              <SidebarGroupLabel className="px-3 py-2 text-[10px] uppercase tracking-wide">
                <GitCommitIcon className="mr-1 inline-block size-3" />
                Changes
                <span className="ml-1 text-muted-foreground">
                  ({commits.length})
                </span>
              </SidebarGroupLabel>
              <SidebarGroupContent>
                <SidebarMenu>
                  <SidebarMenuItem>
                    <SidebarMenuButton
                      className="h-auto py-2"
                      isActive={!selectedCommit}
                      onClick={() => onSelectCommit?.(null)}
                    >
                      <div className="flex flex-col items-start">
                        <span className="font-medium text-xs">All Changes</span>
                        <span className="text-[10px] text-muted-foreground">
                          {files.length} files changed
                        </span>
                      </div>
                    </SidebarMenuButton>
                  </SidebarMenuItem>
                  {commits.length === 0 && (
                    <div className="px-3 py-2 text-[10px] text-muted-foreground">
                      No commits available
                    </div>
                  )}
                  {commits.map((commit) => (
                    <SidebarMenuItem key={commit.sha}>
                      <SidebarMenuButton
                        className="h-auto py-2"
                        isActive={selectedCommit === commit.sha}
                        onClick={() => onSelectCommit?.(commit.sha)}
                      >
                        <div className="flex flex-col items-start">
                          <span className="truncate text-xs">
                            {commit.message}
                          </span>
                          <div className="flex items-center gap-2 text-[10px] text-muted-foreground">
                            <code className="font-mono">
                              {commit.sha.slice(0, 7)}
                            </code>
                            <span>{commit.authorName}</span>
                          </div>
                        </div>
                      </SidebarMenuButton>
                    </SidebarMenuItem>
                  ))}
                </SidebarMenu>
              </SidebarGroupContent>
            </SidebarGroup>

            <SidebarGroup className="border-t p-0">
              <SidebarGroupLabel className="px-3 py-2 text-[10px] uppercase tracking-wide">
                <FileIcon className="mr-1 inline-block size-3" />
                Files
                <span className="ml-1 text-muted-foreground">
                  ({files.length})
                </span>
              </SidebarGroupLabel>
              <SidebarGroupContent>
                <FileList
                  files={files}
                  selectedFile={selectedFile}
                  onSelectFile={onSelectFile}
                />
              </SidebarGroupContent>
            </SidebarGroup>
          </ScrollArea>
        </SidebarContent>
        <SidebarRail />
      </Sidebar>
      <SidebarInset className="h-screen overflow-hidden">
        {children}
      </SidebarInset>
    </SidebarProvider>
  );
}

interface FileListProps {
  files: ChangedFile[];
  selectedFile?: string;
  onSelectFile: (path: string) => void;
}

function FileList({ files, selectedFile, onSelectFile }: FileListProps) {
  const statusColors = {
    added: "text-success",
    modified: "text-warning",
    deleted: "text-destructive",
  };

  const statusLabels = {
    added: "A",
    modified: "M",
    deleted: "D",
  };

  return (
    <SidebarMenu>
      {files.map((file) => {
        const fileName = file.path.split("/").pop() ?? file.path;
        const dirPath = file.path.includes("/")
          ? file.path.substring(0, file.path.lastIndexOf("/"))
          : null;

        return (
          <SidebarMenuItem key={file.path}>
            <SidebarMenuButton
              className="h-auto py-1.5"
              isActive={selectedFile === file.path}
              onClick={() => onSelectFile(file.path)}
            >
              <div className="flex w-full items-center gap-2">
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
              </div>
            </SidebarMenuButton>
          </SidebarMenuItem>
        );
      })}
    </SidebarMenu>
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
