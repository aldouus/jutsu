"use client";

import { MultiFileDiff } from "@pierre/diffs/react";
import { registerThemes } from "@/lib/diff-registry";
import type { FileStatus } from "@/lib/types/change";
import { DiffFileHeader } from "./diff-file-header";

interface DiffViewerProps {
  filePath: string;
  fileStatus: FileStatus;
  oldContent?: string;
  newContent?: string;
}

registerThemes();

export function DiffViewer({
  filePath,
  fileStatus,
  oldContent,
  newContent,
}: DiffViewerProps) {
  const hasContent = oldContent !== undefined || newContent !== undefined;

  if (!hasContent) {
    return (
      <div className="flex h-full flex-col">
        <DiffFileHeader path={filePath} status={fileStatus} />
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          <span>No diff content available</span>
        </div>
      </div>
    );
  }

  const fileName = filePath.split("/").pop() ?? filePath;

  return (
    <div className="flex h-full flex-col overflow-hidden">
      <DiffFileHeader path={filePath} status={fileStatus} />
      <div className="flex-1 overflow-auto">
        <MultiFileDiff
          oldFile={{ name: fileName, contents: oldContent ?? "" }}
          newFile={{ name: fileName, contents: newContent ?? "" }}
          options={{
            diffStyle: "split",
            theme: {
              dark: "tokyo-night",
              light: "tokyo-night-light",
            },
          }}
        />
      </div>
    </div>
  );
}
