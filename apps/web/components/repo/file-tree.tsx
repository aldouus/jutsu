"use client";

import { Effect } from "effect";
import { ChevronDownIcon, ChevronRightIcon, LoaderIcon } from "lucide-react";
import Link from "next/link";
import { useCallback, useEffect, useMemo, useState } from "react";
import type { FileStatus } from "@/lib/types/change";
import { FileTypeIcon } from "./file-type-icon";
import { Button } from "../ui/button";

export interface FileItem {
  id: string;
  path: string;
  blob_id?: string;
}

export interface TreeEntry {
  name: string;
  path: string;
  type: "blob" | "tree" | string;
}

interface TreeNode {
  name: string;
  path: string;
  type: "file" | "directory";
  blobId?: string;
  children: TreeNode[];
}

interface FileTreeProps {
  files: FileItem[];
  treeEntries?: TreeEntry[];
  repositoryId?: string;
  bookmarkId?: string;
  owner: string;
  repo: string;
  selectedPath?: string;
  onFileSelect?: (path: string, blobId?: string) => void;
  onFileHover?: (path: string, blobId?: string) => void;
  fileStatuses?: Map<string, FileStatus>;
}

function getStatusDotClass(status: FileStatus): string {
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

function buildTree(files: FileItem[]): TreeNode[] {
  const root: TreeNode = {
    name: "",
    path: "",
    type: "directory",
    children: [],
  };

  for (const file of files) {
    if (!file.path) continue;

    const parts = file.path.split("/");
    let currentNode = root;

    for (let i = 0; i < parts.length; i++) {
      const part = parts[i]!;
      const isFile = i === parts.length - 1;
      const currentPath = parts.slice(0, i + 1).join("/");

      let child = currentNode.children.find((c) => c.name === part);

      if (!child) {
        child = {
          name: part,
          path: currentPath,
          type: isFile ? "file" : "directory",
          blobId: isFile ? file.blob_id : undefined,
          children: [],
        };
        currentNode.children.push(child);
      }

      currentNode = child;
    }
  }

  return sortNodes(root.children);
}

function treeEntriesToNodes(
  entries: TreeEntry[],
  parentPath?: string,
): TreeNode[] {
  const nodes: TreeNode[] = entries.map((entry) => {
    // Ensure paths are fully qualified — backend may return relative paths
    const fullPath =
      parentPath && !entry.path.startsWith(`${parentPath}/`)
        ? `${parentPath}/${entry.path}`
        : entry.path;
    return {
      name: entry.name,
      path: fullPath,
      type: entry.type === "tree" ? "directory" : "file",
      children: [],
    };
  });
  return sortNodes(nodes);
}

function sortNodes(nodes: TreeNode[]): TreeNode[] {
  return nodes
    .map((node) => ({
      ...node,
      children: sortNodes(node.children),
    }))
    .sort((a, b) => {
      if (a.type !== b.type) {
        return a.type === "directory" ? -1 : 1;
      }
      return a.name.localeCompare(b.name);
    });
}

function StatusDot({ status }: { status: FileStatus }) {
  return (
    <span
      className={`ml-auto size-2 shrink-0 rounded-full ${getStatusDotClass(status)}`}
    />
  );
}

const childrenCache = new Map<string, TreeNode[]>();

function LazyTreeNodeItem({
  node,
  owner,
  repo,
  repositoryId,
  bookmarkId,
  selectedPath,
  depth = 0,
  defaultExpanded = false,
  onFileSelect,
  onFileHover,
  fileStatuses,
}: {
  node: TreeNode;
  owner: string;
  repo: string;
  repositoryId: string;
  bookmarkId: string;
  selectedPath?: string;
  depth?: number;
  defaultExpanded?: boolean;
  onFileSelect?: (path: string, blobId?: string) => void;
  onFileHover?: (path: string, blobId?: string) => void;
  fileStatuses?: Map<string, FileStatus>;
}) {
  const isSelected = node.path === selectedPath;
  const isInPath = selectedPath?.startsWith(`${node.path}/`);
  const [isExpanded, setIsExpanded] = useState(defaultExpanded || isInPath);
  const [children, setChildren] = useState<TreeNode[]>(
    () => childrenCache.get(node.path) ?? [],
  );
  const [isLoading, setIsLoading] = useState(false);
  const status = fileStatuses?.get(node.path);

  const fetchChildren = useCallback(() => {
    if (children.length > 0) return;

    setIsLoading(true);
    const params = new URLSearchParams({
      repository_id: repositoryId,
      bookmark_id: bookmarkId,
      path: node.path,
    });

    const program = Effect.gen(function* () {
      const response = yield* Effect.tryPromise({
        try: () => fetch(`/api/files/tree?${params}`),
        catch: (e) => e as Error,
      });
      if (!response.ok)
        return yield* Effect.fail(new Error("Failed to fetch tree"));
      const json = yield* Effect.promise(() => response.json());
      const entries: TreeEntry[] = Array.isArray(json?.data) ? json.data : [];
      return treeEntriesToNodes(entries, node.path);
    });

    Effect.runPromise(program).then(
      (nodes) => {
        childrenCache.set(node.path, nodes);
        setChildren(nodes);
        setIsLoading(false);
      },
      () => {
        setIsLoading(false);
      },
    );
  }, [node.path, children.length, repositoryId, bookmarkId]);

  const handleToggle = useCallback(() => {
    if (node.type !== "directory") return;

    if (isExpanded) {
      setIsExpanded(false);
      return;
    }

    setIsExpanded(true);
    fetchChildren();
  }, [node.type, isExpanded, fetchChildren]);

  // Auto-fetch children for directories expanded via URL-restored path
  useEffect(() => {
    if (
      isExpanded &&
      node.type === "directory" &&
      children.length === 0 &&
      !isLoading
    ) {
      fetchChildren();
    }
  }, []); // Only on mount

  return (
    <li>
      {node.type === "directory" ? (
        <Button
          variant="ghost"
          onClick={handleToggle}
          className={`flex w-full items-center justify-start gap-1.5 rounded-sm px-2 py-1 text-left text-sm hover:bg-muted/50 active:scale-100 ${
            isInPath ? "text-foreground" : "text-muted-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8}px` }}
        >
          {isLoading ? (
            <LoaderIcon className="size-3.5 shrink-0 animate-spin" />
          ) : isExpanded ? (
            <ChevronDownIcon className="size-3.5 shrink-0" />
          ) : (
            <ChevronRightIcon className="size-3.5 shrink-0" />
          )}
          <FileTypeIcon
            name={node.name}
            type="directory"
            className="size-4 shrink-0"
          />
          <span className="truncate">{node.name}</span>
        </Button>
      ) : onFileSelect ? (
        <Button
          variant="ghost"
          onClick={() => onFileSelect(node.path, node.blobId)}
          onMouseEnter={
            onFileHover ? () => onFileHover(node.path, node.blobId) : undefined
          }
          className={`flex w-full items-center justify-start gap-1.5 rounded-sm px-2 py-1 text-left text-sm hover:bg-muted/50 ${
            isSelected
              ? "bg-primary/10 text-primary"
              : "text-muted-foreground hover:text-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8 + 18}px` }}
        >
          <FileTypeIcon
            name={node.name}
            type="file"
            className="size-4 shrink-0"
          />
          <span className="min-w-0 truncate">{node.name}</span>
          {status && <StatusDot status={status} />}
        </Button>
      ) : (
        <Link
          href={`/${owner}/${repo}/files/${node.path}`}
          className={`flex w-full items-center gap-1.5 rounded-sm px-2 py-1 text-sm hover:bg-muted/50 ${
            isSelected
              ? "bg-primary/10 text-primary"
              : "text-muted-foreground hover:text-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8 + 18}px` }}
        >
          <FileTypeIcon
            name={node.name}
            type="file"
            className="size-4 shrink-0"
          />
          <span className="min-w-0 truncate">{node.name}</span>
          {status && <StatusDot status={status} />}
        </Link>
      )}
      {node.type === "directory" && isExpanded && children.length > 0 && (
        <ul>
          {children.map((child) => (
            <LazyTreeNodeItem
              key={child.path}
              node={child}
              owner={owner}
              repo={repo}
              repositoryId={repositoryId}
              bookmarkId={bookmarkId}
              selectedPath={selectedPath}
              depth={depth + 1}
              onFileSelect={onFileSelect}
              onFileHover={onFileHover}
              fileStatuses={fileStatuses}
            />
          ))}
        </ul>
      )}
    </li>
  );
}

function TreeNodeItem({
  node,
  owner,
  repo,
  selectedPath,
  depth = 0,
  defaultExpanded = false,
  onFileSelect,
  onFileHover,
  fileStatuses,
}: {
  node: TreeNode;
  owner: string;
  repo: string;
  selectedPath?: string;
  depth?: number;
  defaultExpanded?: boolean;
  onFileSelect?: (path: string, blobId?: string) => void;
  onFileHover?: (path: string, blobId?: string) => void;
  fileStatuses?: Map<string, FileStatus>;
}) {
  const isSelected = node.path === selectedPath;
  const isInPath = selectedPath?.startsWith(`${node.path}/`);
  const [isExpanded, setIsExpanded] = useState(defaultExpanded || isInPath);
  const status = fileStatuses?.get(node.path);

  const handleToggle = () => {
    if (node.type === "directory") {
      setIsExpanded(!isExpanded);
    }
  };

  return (
    <li>
      {node.type === "directory" ? (
        <Button
          variant="ghost"
          onClick={handleToggle}
          className={`flex w-full items-center justify-start gap-1.5 rounded-sm px-2 py-1 text-left text-sm hover:bg-muted/50 active:scale-100 ${
            isInPath ? "text-foreground" : "text-muted-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8}px` }}
        >
          {isExpanded ? (
            <ChevronDownIcon className="size-3.5 shrink-0" />
          ) : (
            <ChevronRightIcon className="size-3.5 shrink-0" />
          )}
          <FileTypeIcon
            name={node.name}
            type="directory"
            className="size-4 shrink-0"
          />
          <span className="truncate">{node.name}</span>
        </Button>
      ) : onFileSelect ? (
        <Button
          variant="ghost"
          onClick={() => onFileSelect(node.path, node.blobId)}
          onMouseEnter={
            onFileHover ? () => onFileHover(node.path, node.blobId) : undefined
          }
          className={`flex w-full items-center justify-start gap-1.5 rounded-sm px-2 py-1 text-left text-sm hover:bg-muted/50 ${
            isSelected
              ? "bg-primary/10 text-primary"
              : "text-muted-foreground hover:text-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8 + 18}px` }}
        >
          <FileTypeIcon
            name={node.name}
            type="file"
            className="size-4 shrink-0"
          />
          <span className="min-w-0 truncate">{node.name}</span>
          {status && <StatusDot status={status} />}
        </Button>
      ) : (
        <Link
          href={`/${owner}/${repo}/files/${node.path}`}
          className={`flex w-full items-center gap-1.5 rounded-sm px-2 py-1 text-sm hover:bg-muted/50 ${
            isSelected
              ? "bg-primary/10 text-primary"
              : "text-muted-foreground hover:text-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8 + 18}px` }}
        >
          <FileTypeIcon
            name={node.name}
            type="file"
            className="size-4 shrink-0"
          />
          <span className="min-w-0 truncate">{node.name}</span>
          {status && <StatusDot status={status} />}
        </Link>
      )}
      {node.type === "directory" && isExpanded && node.children.length > 0 && (
        <ul>
          {node.children.map((child) => (
            <TreeNodeItem
              key={child.path}
              node={child}
              owner={owner}
              repo={repo}
              selectedPath={selectedPath}
              depth={depth + 1}
              defaultExpanded={isInPath}
              onFileSelect={onFileSelect}
              onFileHover={onFileHover}
              fileStatuses={fileStatuses}
            />
          ))}
        </ul>
      )}
    </li>
  );
}

export function FileTree({
  files,
  treeEntries,
  repositoryId,
  bookmarkId,
  owner,
  repo,
  selectedPath,
  onFileSelect,
  onFileHover,
  fileStatuses,
}: FileTreeProps) {
  const useLazy =
    treeEntries && treeEntries.length > 0 && repositoryId && bookmarkId;

  const tree = useMemo(
    () => (useLazy ? treeEntriesToNodes(treeEntries) : buildTree(files)),
    [useLazy, treeEntries, files],
  );

  if (tree.length === 0) {
    return (
      <div className="p-4 text-center text-muted-foreground text-sm">
        No files in this repository
      </div>
    );
  }

  if (useLazy) {
    return (
      <nav className="overflow-auto py-2">
        <ul>
          {tree.map((node) => (
            <LazyTreeNodeItem
              key={node.path}
              node={node}
              owner={owner}
              repo={repo}
              repositoryId={repositoryId}
              bookmarkId={bookmarkId}
              selectedPath={selectedPath}
              defaultExpanded={false}
              onFileSelect={onFileSelect}
              onFileHover={onFileHover}
              fileStatuses={fileStatuses}
            />
          ))}
        </ul>
      </nav>
    );
  }

  return (
    <nav className="overflow-auto py-2">
      <ul>
        {tree.map((node) => (
          <TreeNodeItem
            key={node.path}
            node={node}
            owner={owner}
            repo={repo}
            selectedPath={selectedPath}
            defaultExpanded={false}
            onFileSelect={onFileSelect}
            onFileHover={onFileHover}
            fileStatuses={fileStatuses}
          />
        ))}
      </ul>
    </nav>
  );
}
