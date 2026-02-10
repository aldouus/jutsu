"use client";

import {
  ChevronDownIcon,
  ChevronRightIcon,
  FileIcon,
  FolderIcon,
  GitMergeIcon,
} from "lucide-react";
import { useCallback, useMemo, useState, useTransition } from "react";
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
import { toastManager } from "@/components/ui/toast";
import type { ChangedFile, FileStatus } from "@/lib/types/change";
import type { PullRequest, PullRequestCommit } from "@/lib/types/pull-request";
import { cn } from "@/lib/utils";
import type { MergePullRequestContext } from "./actions";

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

interface PrFileBrowserProps {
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
  owner: { username: string; avatarUrl?: string };
  repoName: string;
}

function getStatusColor(status: FileStatus): string {
  switch (status) {
    case "added":
      return "text-emerald-400";
    case "modified":
      return "text-amber-400";
    case "deleted":
      return "text-red-400";
    default:
      return "text-muted-foreground";
  }
}

function getStatusDot(status: FileStatus): string {
  switch (status) {
    case "added":
      return "bg-emerald-400";
    case "modified":
      return "bg-amber-400";
    case "deleted":
      return "bg-red-400";
    default:
      return "bg-muted-foreground";
  }
}

function getStatusLabel(status: FileStatus): string {
  switch (status) {
    case "added":
      return "A";
    case "modified":
      return "M";
    case "deleted":
      return "D";
    default:
      return "?";
  }
}

interface FileTreeNode {
  name: string;
  path: string;
  isDirectory: boolean;
  status?: FileStatus;
  children: FileTreeNode[];
}

function buildFileTree(files: ChangedFile[]): FileTreeNode[] {
  const root: FileTreeNode[] = [];

  for (const file of files) {
    const parts = file.path.split("/");
    let currentLevel = root;

    for (let i = 0; i < parts.length; i++) {
      const part = parts[i];
      if (!part) continue;
      const isLast = i === parts.length - 1;
      const existing = currentLevel.find((n) => n.name === part);

      if (existing) {
        if (isLast) {
          existing.status = file.status;
          existing.isDirectory = false;
          existing.path = file.path;
        }
        currentLevel = existing.children;
      } else {
        const node: FileTreeNode = {
          name: part,
          path: isLast ? file.path : parts.slice(0, i + 1).join("/"),
          isDirectory: !isLast,
          status: isLast ? file.status : undefined,
          children: [],
        };
        currentLevel.push(node);
        currentLevel = node.children;
      }
    }
  }

  // Collapse single-child directories
  function collapse(nodes: FileTreeNode[]): FileTreeNode[] {
    return nodes.map((node) => {
      if (
        node.isDirectory &&
        node.children.length === 1 &&
        node.children[0]?.isDirectory
      ) {
        const child = node.children[0];
        return {
          ...child,
          name: `${node.name}/${child.name}`,
          children: collapse(child.children),
        };
      }
      return { ...node, children: collapse(node.children) };
    });
  }

  return collapse(root);
}

function FileTreeItem({
  node,
  selectedFile,
  onSelectFile,
  depth = 0,
}: {
  node: FileTreeNode;
  selectedFile?: string;
  onSelectFile: (path: string) => void;
  depth?: number;
}) {
  const [expanded, setExpanded] = useState(true);
  const isSelected = !node.isDirectory && selectedFile === node.path;

  if (node.isDirectory) {
    return (
      <div>
        <button
          type="button"
          onClick={() => setExpanded(!expanded)}
          className="group flex w-full items-center gap-1.5 py-1 pr-2 text-left text-muted-foreground text-xs transition-colors hover:text-foreground"
          style={{ paddingLeft: `${depth * 12 + 8}px` }}
        >
          {expanded ? (
            <ChevronDownIcon className="size-3 shrink-0 opacity-50" />
          ) : (
            <ChevronRightIcon className="size-3 shrink-0 opacity-50" />
          )}
          <FolderIcon className="size-3.5 shrink-0 text-muted-foreground/70" />
          <span className="truncate">{node.name}</span>
        </button>
        {expanded && (
          <div>
            {node.children.map((child) => (
              <FileTreeItem
                key={child.path}
                node={child}
                selectedFile={selectedFile}
                onSelectFile={onSelectFile}
                depth={depth + 1}
              />
            ))}
          </div>
        )}
      </div>
    );
  }

  return (
    <button
      type="button"
      onClick={() => onSelectFile(node.path)}
      className={cn(
        "group flex w-full items-center gap-1.5 py-1 pr-2 text-left text-xs transition-colors",
        isSelected
          ? "bg-accent text-foreground"
          : "text-muted-foreground hover:bg-accent/50 hover:text-foreground",
      )}
      style={{ paddingLeft: `${depth * 12 + 8}px` }}
    >
      <span className="size-3 shrink-0" />
      <FileIcon className="size-3.5 shrink-0 opacity-60" />
      <span className="min-w-0 flex-1 truncate">{node.name}</span>
      {node.status && (
        <span
          className={cn(
            "shrink-0 font-mono font-semibold text-[10px]",
            getStatusColor(node.status),
          )}
        >
          {getStatusLabel(node.status)}
        </span>
      )}
    </button>
  );
}

function FlatFileItem({
  file,
  isSelected,
  onSelectFile,
}: {
  file: ChangedFile;
  isSelected: boolean;
  onSelectFile: (path: string) => void;
}) {
  const parts = file.path.split("/");
  const filename = parts.pop() ?? file.path;
  const dir = parts.length > 0 ? parts.join("/") : null;

  return (
    <button
      type="button"
      onClick={() => onSelectFile(file.path)}
      className={cn(
        "group flex w-full items-center gap-2 px-3 py-1.5 text-left text-xs transition-colors",
        isSelected
          ? "bg-accent text-foreground"
          : "text-muted-foreground hover:bg-accent/50 hover:text-foreground",
      )}
    >
      <span
        className={cn(
          "size-1.5 shrink-0 rounded-full",
          getStatusDot(file.status),
        )}
      />
      <div className="min-w-0 flex-1">
        <div className="truncate font-medium text-foreground/90">
          {filename}
        </div>
        {dir && (
          <div className="truncate text-[10px] text-muted-foreground/70">
            {dir}
          </div>
        )}
      </div>
      <span
        className={cn(
          "shrink-0 font-mono font-semibold text-[10px]",
          getStatusColor(file.status),
        )}
      >
        {getStatusLabel(file.status)}
      </span>
    </button>
  );
}

export function PrFileBrowser({
  pullRequest,
  files,
  commits,
  selectedFile,
  onSelectFile,
  canMerge,
  onMerge,
  owner,
  repoName,
}: PrFileBrowserProps) {
  const [strategy, setStrategy] = useState<MergeStrategy>("rebase");
  const [isPending, startTransition] = useTransition();
  const [viewMode, setViewMode] = useState<"flat" | "tree">("flat");

  const fileTree = useMemo(() => buildFileTree(files), [files]);
  const hasDeepPaths = useMemo(
    () => files.some((f) => f.path.includes("/")),
    [files],
  );

  const handleMerge = useCallback(() => {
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
  }, [pullRequest, onMerge, strategy, owner.username, repoName]);

  const isMerged = pullRequest.status === "merged";
  const isClosed = pullRequest.status === "closed";
  const canPerformMerge = canMerge && !isMerged && !isClosed;

  const addedCount = files.filter((f) => f.status === "added").length;
  const modifiedCount = files.filter((f) => f.status === "modified").length;
  const deletedCount = files.filter((f) => f.status === "deleted").length;

  return (
    <div className="flex w-56 shrink-0 flex-col border-border/60 border-r bg-muted/10 lg:w-60">
      {/* PR header */}
      <div className="border-border/60 border-b px-3 py-3">
        <div className="flex items-center gap-2">
          <StatusBadge status={pullRequest.status} />
          {pullRequest.number != null && (
            <span className="font-mono text-muted-foreground text-xs">
              #{pullRequest.number}
            </span>
          )}
        </div>
        <h2 className="mt-1.5 line-clamp-2 font-medium text-sm leading-snug">
          {pullRequest.title}
        </h2>
        <div className="mt-2 flex items-center gap-3 text-[10px] text-muted-foreground">
          <span>
            {commits.length} commit{commits.length !== 1 ? "s" : ""}
          </span>
          <span className="text-border">&middot;</span>
          <span>
            {files.length} file{files.length !== 1 ? "s" : ""}
          </span>
        </div>
      </div>

      {/* Merge controls */}
      {canPerformMerge && (
        <div className="border-border/60 border-b px-3 py-2.5">
          <div className="flex items-center gap-1">
            <Button
              size="sm"
              className="flex-1"
              onClick={handleMerge}
              disabled={isPending}
            >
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

      {/* Files header with counts */}
      <div className="flex items-center justify-between border-border/40 border-b px-3 py-2">
        <div className="flex items-center gap-2">
          <span className="font-semibold text-[10px] text-muted-foreground uppercase tracking-wider">
            Files
          </span>
          <div className="flex items-center gap-1.5 font-mono text-[10px]">
            {addedCount > 0 && (
              <span className="text-emerald-400">{addedCount}A</span>
            )}
            {modifiedCount > 0 && (
              <span className="text-amber-400">{modifiedCount}M</span>
            )}
            {deletedCount > 0 && (
              <span className="text-red-400">{deletedCount}D</span>
            )}
          </div>
        </div>
        {hasDeepPaths && (
          <button
            type="button"
            onClick={() => setViewMode(viewMode === "flat" ? "tree" : "flat")}
            className="text-[10px] text-muted-foreground transition-colors hover:text-foreground"
            title={viewMode === "flat" ? "Show as tree" : "Show as list"}
          >
            {viewMode === "flat" ? "Tree" : "List"}
          </button>
        )}
      </div>

      {/* File list */}
      <ScrollArea orientation="vertical" className="min-h-0 flex-1">
        <div className="py-1">
          {viewMode === "tree"
            ? fileTree.map((node) => (
                <FileTreeItem
                  key={node.path}
                  node={node}
                  selectedFile={selectedFile}
                  onSelectFile={onSelectFile}
                />
              ))
            : files.map((file) => (
                <FlatFileItem
                  key={file.path}
                  file={file}
                  isSelected={selectedFile === file.path}
                  onSelectFile={onSelectFile}
                />
              ))}
        </div>
      </ScrollArea>
    </div>
  );
}

function StatusBadge({ status }: { status: PullRequest["status"] }) {
  const styles = {
    open: "bg-emerald-500/15 text-emerald-400 border-emerald-500/20",
    closed: "bg-muted text-muted-foreground border-border",
    merged: "bg-purple-500/15 text-purple-400 border-purple-500/20",
  };

  return (
    <span
      className={cn(
        "rounded-full border px-2 py-0.5 font-medium text-[10px] capitalize",
        styles[status],
      )}
    >
      {status}
    </span>
  );
}
