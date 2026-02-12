"use client";

import { Button } from "@/components/ui/button";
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
  const safeFiles = Array.isArray(files) ? files : [];

  if (safeFiles.length === 0) {
    return (
      <div className="px-3 py-2 text-xs text-muted-foreground">
        No files changed
      </div>
    );
  }

  return (
    <div className="flex flex-col gap-0.5 p-2">
      {safeFiles.map((file) => {
        const { directories, filename } = splitPath(file.path);
        const isSelected = selectedFile === file.path;

        return (
          <Button
            key={file.path}
            variant="ghost"
            onClick={() => onSelectFile(file.path)}
            className={cn(
              "w-full justify-between",
              isSelected && "bg-accent",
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
          </Button>
        );
      })}
    </div>
  );
}
