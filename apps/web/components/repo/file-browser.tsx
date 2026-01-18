"use client";

import { FileIcon, FolderIcon } from "lucide-react";
import Link from "next/link";
import { useMemo } from "react";

interface FileItem {
  id: string;
  path: string;
  type: "file" | "directory";
}

interface FileBrowserProps {
  files: Array<{ id?: string; path?: string }>;
  owner: string;
  repo: string;
  currentPath?: string;
  hasHeader?: boolean;
}

function buildFileTree(
  files: Array<{ id?: string; path?: string }>,
  currentPath: string,
): FileItem[] {
  if (!Array.isArray(files)) {
    return [];
  }

  const items: Map<string, FileItem> = new Map();
  const prefix = currentPath ? `${currentPath}/` : "";

  for (const file of files) {
    if (!file.path) continue;

    const relativePath = currentPath
      ? file.path.startsWith(prefix)
        ? file.path.slice(prefix.length)
        : null
      : file.path;

    if (!relativePath) continue;

    const parts = relativePath.split("/");
    const name = parts[0];

    if (!name) continue;

    if (parts.length === 1) {
      items.set(name, {
        id: file.id ?? name,
        path: name,
        type: "file",
      });
    } else {
      if (!items.has(name)) {
        items.set(name, {
          id: name,
          path: name,
          type: "directory",
        });
      }
    }
  }

  return Array.from(items.values()).toSorted((a, b) => {
    if (a.type !== b.type) {
      return a.type === "directory" ? -1 : 1;
    }
    return a.path.localeCompare(b.path);
  });
}

export function FileBrowser({
  files,
  owner,
  repo,
  currentPath = "",
  hasHeader = false,
}: FileBrowserProps) {
  const fileItems = useMemo(
    () => buildFileTree(files, currentPath),
    [files, currentPath],
  );

  if (fileItems.length === 0) {
    return (
      <div className="rounded-lg border p-8 text-center text-muted-foreground text-sm">
        No files in this repository yet.
      </div>
    );
  }

  return (
    <div
      className={`overflow-hidden border ${hasHeader ? "rounded-b-lg border-t-0" : "rounded-lg"}`}
    >
      <ul className="divide-y">
        {fileItems.map((item) => (
          <li key={item.id}>
            <Link
              href={
                item.type === "directory"
                  ? `/${owner}/${repo}/tree/${currentPath ? `${currentPath}/` : ""}${item.path}`
                  : `/${owner}/${repo}/blob/${currentPath ? `${currentPath}/` : ""}${item.path}`
              }
              className="flex items-center gap-3 px-4 py-2.5 transition-colors hover:bg-muted/50"
            >
              {item.type === "directory" ? (
                <FolderIcon className="size-4 text-primary" />
              ) : (
                <FileIcon className="size-4 text-muted-foreground" />
              )}
              <span className="text-sm">{item.path}</span>
            </Link>
          </li>
        ))}
      </ul>
    </div>
  );
}
