"use client";

import { File } from "@pierre/diffs/react";
import dynamic from "next/dynamic";
import { useEffect, useRef, useState } from "react";
import { Skeleton } from "@/components/ui/skeleton";
import { DIFFS_UNSAFE_CSS, registerThemes } from "@/lib/diff-registry";

const VirtualFileViewer = dynamic(() => import("./virtual-file-viewer"), {
  ssr: false,
});

registerThemes();

const MAX_DISPLAY_BYTES = 524_288; // 512 KB
const MAX_PROGRESSIVE_BYTES = 5_242_880; // 5 MB — stop loading beyond this
const MAX_FILE_SIZE = 10_485_760; // 10 MB — don't load at all beyond this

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
  const [tooLarge, setTooLarge] = useState(false);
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
        const totalSize = fileSizeHeader ? Number.parseInt(fileSizeHeader, 10) : null;
        if (totalSize && totalSize > MAX_FILE_SIZE) {
          setTooLarge(true);
          setFileSize(totalSize);
          setContent(null);
        } else {
          const isTruncated = response.headers.get("X-Content-Truncated") === "true";
          setContent(text);
          setFileSize(totalSize);
          setTruncated(isTruncated);
        }
      } catch (e) {
        setError(e instanceof Error ? e.message : "Failed to load file");
      } finally {
        setIsLoading(false);
      }
    }

    fetchContent();
  }, [blobId]);

  // Single follow-up fetch for the remainder after initial truncated fetch
  useEffect(() => {
    if (!truncated || !content || !fileSize || !blobId) return;
    if (fileSize > MAX_PROGRESSIVE_BYTES) return;

    chunkAbortRef.current?.abort();
    const abortController = new AbortController();
    chunkAbortRef.current = abortController;

    const currentOffset = new TextEncoder().encode(content).byteLength;
    if (currentOffset >= fileSize || currentOffset >= MAX_PROGRESSIVE_BYTES)
      return;

    setIsLoadingMore(true);

    const params = new URLSearchParams({
      max_bytes: String(MAX_PROGRESSIVE_BYTES - currentOffset),
      offset: String(currentOffset),
    });

    fetch(`/api/blobs/${blobId}/content?${params}`, {
      signal: abortController.signal,
    })
      .then(async (response) => {
        if (!response.ok || abortController.signal.aborted) return;
        const remainder = await response.text();
        if (abortController.signal.aborted || !remainder) return;
        setContent(content + remainder);
        setTruncated(
          response.headers.get("X-Content-Truncated") === "true",
        );
        setIsLoadingMore(false);
      })
      .catch(() => {
        if (!abortController.signal.aborted) setIsLoadingMore(false);
      });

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

  if (tooLarge) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 flex-col items-center justify-center gap-3 p-8 text-muted-foreground">
          <p className="text-sm">
            File too large to display{fileSize ? ` (${formatBytes(fileSize)})` : ""}
          </p>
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

  const contentByteSize = new TextEncoder().encode(content).byteLength;
  const hitProgressiveCap = !isLoadingMore && truncated && fileSize && contentByteSize >= MAX_PROGRESSIVE_BYTES;

  const loadingMoreNotice = isLoadingMore && fileSize ? (
    <div className="border-b bg-blue-50 px-4 py-2 text-xs text-blue-800 dark:bg-blue-950/30 dark:text-blue-200">
      Loading more content... ({formatBytes(contentByteSize)} of {formatBytes(fileSize)})
    </div>
  ) : hitProgressiveCap ? (
    <div className="border-b bg-amber-50 px-4 py-2 text-xs text-amber-800 dark:bg-amber-950/30 dark:text-amber-200">
      Showing first {formatBytes(MAX_PROGRESSIVE_BYTES)} of {formatBytes(fileSize)} — file too large to display in full
    </div>
  ) : null;

  const isLargeFile = contentByteSize > MAX_DISPLAY_BYTES;

  if (isLargeFile) {
    const lines = content.split("\n");
    const ext = fileName.split(".").pop() ?? "";
    return (
      <div className="flex h-full flex-col overflow-hidden">
        {loadingMoreNotice}
        <VirtualFileViewer lines={lines} lang={ext} fileName={fileName} />
      </div>
    );
  }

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
