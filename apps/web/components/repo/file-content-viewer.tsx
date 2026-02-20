"use client";

import { File } from "@pierre/diffs/react";
import { useEffect, useState } from "react";
import { Skeleton } from "@/components/ui/skeleton";
import { DIFFS_UNSAFE_CSS, registerThemes } from "@/lib/diff-registry";

registerThemes();

interface FileContentViewerProps {
  fileName: string;
  blobId?: string;
}

export function FileContentViewer({
  fileName,
  blobId,
}: FileContentViewerProps) {
  const [content, setContent] = useState<string | null>(null);
  const [isLoading, setIsLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    async function fetchContent() {
      if (!blobId) {
        setError("File content not available");
        setIsLoading(false);
        return;
      }

      try {
        const response = await fetch(`/api/blobs/${blobId}/content`);
        if (!response.ok) {
          throw new Error("Failed to fetch file content");
        }
        const text = await response.text();
        setContent(text);
      } catch (e) {
        setError(e instanceof Error ? e.message : "Failed to load file");
      } finally {
        setIsLoading(false);
      }
    }

    fetchContent();
  }, [blobId]);

  if (isLoading) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex-1 p-4">
          <Skeleton className="mb-2 h-4 w-full" />
          <Skeleton className="mb-2 h-4 w-3/4" />
          <Skeleton className="mb-2 h-4 w-5/6" />
          <Skeleton className="mb-2 h-4 w-2/3" />
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          {error}
        </div>
      </div>
    );
  }

  const isImage = /\.(png|jpg|jpeg|gif|svg|webp|ico)$/i.test(fileName);

  if (isImage && blobId) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 items-center justify-center p-8">
          <img
            src={`/api/blobs/${blobId}/content`}
            alt={fileName}
            className="max-h-full max-w-full object-contain"
          />
        </div>
      </div>
    );
  }

  if (!content) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          Binary file cannot be displayed
        </div>
      </div>
    );
  }

  return (
    <div className="flex h-full flex-col overflow-hidden">
      <File
        file={{
          name: fileName,
          contents: content,
          cacheKey: blobId ?? fileName,
        }}
        options={{
          theme: {
            dark: "tokyo-night",
            light: "tokyo-night-light",
          },
          unsafeCSS: DIFFS_UNSAFE_CSS,
          tokenizeMaxLineLength: 10_000,
        }}
      />
    </div>
  );
}
