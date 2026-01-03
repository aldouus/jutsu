"use client";

import type { FileStatus } from "@/lib/types/change";
import { cn } from "@/lib/utils";

interface DiffFileHeaderProps {
  path: string;
  status: FileStatus;
}

function getStatusBadgeStyles(status: FileStatus): string {
  switch (status) {
    case "added":
      return "bg-success/10 text-success-foreground border-success/30";
    case "modified":
      return "bg-warning/10 text-warning-foreground border-warning/30";
    case "deleted":
      return "bg-destructive/10 text-destructive-foreground border-destructive/30";
    default:
      return "bg-muted text-muted-foreground";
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

function splitPath(path: string): { directories: string[]; filename: string } {
  const parts = path.split("/");
  const filename = parts.pop() ?? "";
  return { directories: parts, filename };
}

export function DiffFileHeader({ path, status }: DiffFileHeaderProps) {
  const { directories, filename } = splitPath(path);

  return (
    <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-2">
      <span
        className={cn(
          "flex size-5 shrink-0 items-center justify-center rounded border font-mono text-[10px] font-medium",
          getStatusBadgeStyles(status),
        )}
      >
        {getStatusLabel(status)}
      </span>
      <span className="min-w-0 truncate font-mono text-sm">
        {directories.length > 0 && (
          <span className="text-muted-foreground">
            {directories.join("/")}/
          </span>
        )}
        <span className="font-medium">{filename}</span>
      </span>
    </div>
  );
}
