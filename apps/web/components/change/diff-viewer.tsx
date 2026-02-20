"use client";

import { MultiFileDiff } from "@pierre/diffs/react";
import { useIsMobile } from "@/hooks/use-mobile";
import { DIFFS_UNSAFE_CSS, registerThemes } from "@/lib/diff-registry";

interface DiffViewerProps {
  filePath: string;
  oldContent?: string;
  newContent?: string;
}

registerThemes();

export function DiffViewer({
  filePath,
  oldContent,
  newContent,
}: DiffViewerProps) {
  const isMobile = useIsMobile();
  const hasContent = oldContent !== undefined || newContent !== undefined;

  if (!hasContent) {
    return (
      <div className="flex h-full items-center justify-center p-8 text-muted-foreground">
        <span>No diff content available</span>
      </div>
    );
  }

  const fileName = filePath.split("/").pop() ?? filePath;

  return (
    <div className="flex h-full flex-col overflow-hidden">
      <div className="flex-1 overflow-auto">
        <MultiFileDiff
          oldFile={{
            name: fileName,
            contents: oldContent ?? "",
            cacheKey: `old:${filePath}`,
          }}
          newFile={{
            name: fileName,
            contents: newContent ?? "",
            cacheKey: `new:${filePath}`,
          }}
          options={{
            diffStyle: isMobile ? "unified" : "split",
            theme: {
              dark: "tokyo-night",
              light: "tokyo-night-light",
            },
            unsafeCSS: DIFFS_UNSAFE_CSS,
            tokenizeMaxLineLength: 10_000,
          }}
        />
      </div>
    </div>
  );
}
