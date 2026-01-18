"use client";

import { ColumnsIcon, RowsIcon } from "lucide-react";
import { Toggle } from "@/components/ui/toggle";
import type { FileStatus } from "@/lib/types/change";
import { cn } from "@/lib/utils";

export type DiffStyle = "split" | "unified";

interface DiffFileHeaderProps {
  path: string;
  status: FileStatus;
  diffStyle?: DiffStyle;
  onDiffStyleChange?: (style: DiffStyle) => void;
  leadingContent?: React.ReactNode;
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

export function DiffFileHeader({
  path,
  status,
  diffStyle,
  onDiffStyleChange,
  leadingContent,
}: DiffFileHeaderProps) {
  const { directories, filename } = splitPath(path);

  return (
    <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-2">
      {leadingContent}
      <span
        className={cn(
          "flex size-5 shrink-0 items-center justify-center rounded border font-medium font-mono text-[10px]",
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
      {diffStyle && onDiffStyleChange && (
        <div className="ml-auto flex items-center gap-0.5">
          <Toggle
            pressed={diffStyle === "split"}
            onPressedChange={() => onDiffStyleChange("split")}
            size="sm"
            aria-label="Split view"
            title="Split view"
          >
            <ColumnsIcon className="size-3.5" />
          </Toggle>
          <Toggle
            pressed={diffStyle === "unified"}
            onPressedChange={() => onDiffStyleChange("unified")}
            size="sm"
            aria-label="Unified view"
            title="Unified view"
          >
            <RowsIcon className="size-3.5" />
          </Toggle>
        </div>
      )}
    </div>
  );
}
