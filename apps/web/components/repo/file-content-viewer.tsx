"use client";

import { File } from "@pierre/diffs/react";
import { useEffect, useRef, useState } from "react";
import { Skeleton } from "@/components/ui/skeleton";
import { DIFFS_UNSAFE_CSS, registerThemes } from "@/lib/diff-registry";

registerThemes();

const MAX_DISPLAY_BYTES = 524_288; // 512 KB
const CHUNK_SIZE = 51_200; // 50 KB
const CHUNK_DELAY_MS = 100;

function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  const kb = bytes / 1024;
  if (kb < 1024) return `${Math.round(kb)} KB`;
  const mb = kb / 1024;
  return `${mb.toFixed(1)} MB`;
}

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
  const [isLoadingMore, setIsLoadingMore] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [fileSize, setFileSize] = useState<number | null>(null);
  const [truncated, setTruncated] = useState(false);
  const chunkAbortRef = useRef<AbortController | null>(null);

  useEffect(() => {
    chunkAbortRef.current?.abort();

    async function fetchContent() {
      if (!blobId) {
        setError("File content not available");
        setIsLoading(false);
        return;
      }

      try {
        const params = new URLSearchParams({ max_bytes: String(MAX_DISPLAY_BYTES) });
        const response = await fetch(`/api/blobs/${blobId}/content?${params}`);
        if (!response.ok) {
          throw new Error("Failed to fetch file content");
        }
        const text = await response.text();
        const fileSizeHeader = response.headers.get("X-File-Size");
        const isTruncated = response.headers.get("X-Content-Truncated") === "true";
        setContent(text);
        setFileSize(fileSizeHeader ? Number.parseInt(fileSizeHeader, 10) : null);
        setTruncated(isTruncated);
      } catch (e) {
        setError(e instanceof Error ? e.message : "Failed to load file");
      } finally {
        setIsLoading(false);
      }
    }

    fetchContent();
  }, [blobId]);

  // Progressive chunk loading
  useEffect(() => {
    if (!truncated || !content || !fileSize || !blobId) return;

    chunkAbortRef.current?.abort();
    const abortController = new AbortController();
    chunkAbortRef.current = abortController;

    let currentContent = content;
    setIsLoadingMore(true);

    async function loadChunks() {
      while (!abortController.signal.aborted) {
        const currentOffset = new TextEncoder().encode(currentContent).byteLength;
        if (currentOffset >= fileSize!) break;

        await new Promise((r) => setTimeout(r, CHUNK_DELAY_MS));
        if (abortController.signal.aborted) break;

        const params = new URLSearchParams({
          max_bytes: String(CHUNK_SIZE),
          offset: String(currentOffset),
        });

        try {
          const response = await fetch(`/api/blobs/${blobId}/content?${params}`, {
            signal: abortController.signal,
          });
          if (!response.ok) break;

          const chunk = await response.text();
          if (!chunk || abortController.signal.aborted) break;

          currentContent = currentContent + chunk;
          setContent(currentContent);

          const chunkTruncated = response.headers.get("X-Content-Truncated") === "true";
          setTruncated(chunkTruncated);

          if (!chunkTruncated) break;
        } catch {
          break;
        }
      }
      if (!abortController.signal.aborted) {
        setIsLoadingMore(false);
      }
    }

    loadChunks();
    return () => abortController.abort();
  }, [truncated && content !== null, fileSize, blobId]);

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

  const loadingMoreNotice = isLoadingMore && fileSize ? (
    <div className="border-b bg-blue-50 px-4 py-2 text-xs text-blue-800 dark:bg-blue-950/30 dark:text-blue-200">
      Loading more content... ({formatBytes(new TextEncoder().encode(content ?? "").byteLength)} of {formatBytes(fileSize)})
    </div>
  ) : null;

  return (
    <div className="flex h-full flex-col overflow-hidden">
      {loadingMoreNotice}
      <File
        file={{
          name: fileName,
          contents: content,
          cacheKey: `${blobId ?? fileName}:${content.length}`,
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
