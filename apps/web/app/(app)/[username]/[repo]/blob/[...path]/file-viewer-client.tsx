"use client";

import { File } from "@pierre/diffs/react";
import { useEffect, useState } from "react";
import { Skeleton } from "@/components/ui/skeleton";
import { registerThemes } from "@/lib/diff-registry";

registerThemes();

interface FileViewerClientProps {
  fileName: string;
  filePath: string;
  repositoryId: string;
  bookmarkId: string;
  owner: string;
  repo: string;
}

export function FileViewerClient({
  fileName,
  filePath,
  repositoryId,
  bookmarkId,
  owner,
  repo,
}: FileViewerClientProps) {
  const isImage = /\.(png|jpg|jpeg|gif|svg|webp|ico)$/i.test(fileName);
  const [content, setContent] = useState<string | null>(null);
  const [isLoading, setIsLoading] = useState(!isImage);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (isImage) return;

    async function fetchContent() {
      if (!repositoryId || !bookmarkId || !filePath) {
        setError("File content not available");
        setIsLoading(false);
        return;
      }

      try {
        const params = new URLSearchParams({
          repository_id: repositoryId,
          bookmark_id: bookmarkId,
          path: filePath,
        });
        const response = await fetch(`/api/files/content?${params}`);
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
  }, [repositoryId, bookmarkId, filePath, isImage]);

  if (isLoading) {
    return (
      <div className="overflow-hidden rounded-lg border">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="p-4">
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
      <div className="overflow-hidden rounded-lg border">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="p-8 text-center text-muted-foreground">{error}</div>
      </div>
    );
  }

  if (isImage) {
    const params = new URLSearchParams({
      repository_id: repositoryId,
      bookmark_id: bookmarkId,
      path: filePath,
    });
    return (
      <div className="overflow-hidden rounded-lg border">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex items-center justify-center p-8">
          <img
            src={`/api/files/content?${params}`}
            alt={fileName}
            className="max-h-full max-w-full object-contain"
          />
        </div>
      </div>
    );
  }

  if (!content) {
    return (
      <div className="overflow-hidden rounded-lg border">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="p-8 text-center text-muted-foreground">
          Binary file cannot be displayed
        </div>
      </div>
    );
  }

  return (
    <div className="overflow-hidden rounded-lg border">
      <File
        file={{
          name: fileName,
          contents: content,
          cacheKey: `${owner}/${repo}:${filePath}`,
        }}
        options={{
          theme: {
            dark: "tokyo-night",
            light: "tokyo-night-light",
          },
          tokenizeMaxLineLength: 10_000,
        }}
      />
    </div>
  );
}
