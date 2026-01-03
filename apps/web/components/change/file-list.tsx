"use client";

import type { ChangedFile, FileStatus } from "@/lib/types/change";
import { cn } from "@/lib/utils";

interface FileListProps {
  files: ChangedFile[];
  selectedFile?: string;
  onSelectFile: (path: string) => void;
}

function getStatusColor(status: FileStatus): string {
  switch (status) {
    case "added":
      return "bg-success";
    case "modified":
      return "bg-warning";
    case "deleted":
      return "bg-destructive";
    default:
      return "bg-muted-foreground";
  }
}

function splitPath(path: string): { directories: string[]; filename: string } {
  const parts = path.split("/");
  const filename = parts.pop() ?? "";
  return { directories: parts, filename };
}

export function FileList({ files, selectedFile, onSelectFile }: FileListProps) {
  return (
    <div className="flex flex-col border-t">
      <span className="px-3 py-2 text-muted-foreground text-[10px] uppercase tracking-wide">
        Changes:
      </span>
      <div className="flex flex-col">
        {files.map((file) => {
          const { directories, filename } = splitPath(file.path);
          const isSelected = selectedFile === file.path;

          return (
            <button
              key={file.path}
              type="button"
              onClick={() => onSelectFile(file.path)}
              className={cn(
                "flex items-center justify-between gap-2 px-3 py-1.5 text-left transition-colors hover:bg-accent",
                isSelected && "bg-warning/20 hover:bg-warning/30",
              )}
            >
              <span className="min-w-0 truncate text-xs">
                {directories.length > 0 && (
                  <span className="text-muted-foreground">
                    {directories.join("/")}/
                  </span>
                )}
                <span className="font-medium">{filename}</span>
              </span>
              <span
                className={cn(
                  "size-2 shrink-0 rounded-full",
                  getStatusColor(file.status),
                )}
              />
            </button>
          );
        })}
      </div>
    </div>
  );
}
