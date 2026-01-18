"use client";

import {
  ChevronDownIcon,
  ChevronRightIcon,
  FileIcon,
  FolderIcon,
} from "lucide-react";
import Link from "next/link";
import { useMemo, useState } from "react";

interface FileItem {
  id: string;
  path: string;
  blob_id?: string;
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
  owner: string;
  repo: string;
  selectedPath?: string;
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

function TreeNodeItem({
  node,
  owner,
  repo,
  selectedPath,
  depth = 0,
  defaultExpanded = false,
}: {
  node: TreeNode;
  owner: string;
  repo: string;
  selectedPath?: string;
  depth?: number;
  defaultExpanded?: boolean;
}) {
  const isSelected = node.path === selectedPath;
  const isInPath = selectedPath?.startsWith(`${node.path}/`);
  const [isExpanded, setIsExpanded] = useState(defaultExpanded || isInPath);

  const handleToggle = () => {
    if (node.type === "directory") {
      setIsExpanded(!isExpanded);
    }
  };

  return (
    <li>
      {node.type === "directory" ? (
        <button
          type="button"
          onClick={handleToggle}
          className={`flex w-full items-center gap-1.5 rounded-sm px-2 py-1 text-left text-sm hover:bg-muted/50 ${
            isInPath ? "text-foreground" : "text-muted-foreground"
          }`}
          style={{ paddingLeft: `${depth * 12 + 8}px` }}
        >
          {isExpanded ? (
            <ChevronDownIcon className="size-3.5 shrink-0" />
          ) : (
            <ChevronRightIcon className="size-3.5 shrink-0" />
          )}
          <FolderIcon className="size-4 shrink-0 text-primary" />
          <span className="truncate">{node.name}</span>
        </button>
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
          <FileIcon className="size-4 shrink-0" />
          <span className="truncate">{node.name}</span>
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
            />
          ))}
        </ul>
      )}
    </li>
  );
}

export function FileTree({ files, owner, repo, selectedPath }: FileTreeProps) {
  const tree = useMemo(() => buildTree(files), [files]);

  if (tree.length === 0) {
    return (
      <div className="p-4 text-center text-muted-foreground text-sm">
        No files in this repository
      </div>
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
            defaultExpanded={true}
          />
        ))}
      </ul>
    </nav>
  );
}
