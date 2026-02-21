"use client";

import { File } from "@pierre/diffs/react";
import dynamic from "next/dynamic";
import { Skeleton } from "@/components/ui/skeleton";
import { registerThemes } from "@/lib/diff-registry";
import { useFileContent } from "@/hooks/use-file-content";

const VirtualFileViewer = dynamic(
  () => import("@/components/repo/virtual-file-viewer"),
  { ssr: false },
);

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

function buildUrl(
  repositoryId: string,
  bookmarkId: string,
  filePath: string,
  maxBytes?: number,
  offset?: number,
): string {
  const params = new URLSearchParams({
    repository_id: repositoryId,
    bookmark_id: bookmarkId,
    path: filePath,
  });
  if (maxBytes) params.set("max_bytes", String(maxBytes));
  if (offset) params.set("offset", String(offset));
  return `/api/files/content?${params}`;
}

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

  // Initial chunk fetch
  const initialUrl =
    !isImage && repositoryId && bookmarkId && filePath
      ? buildUrl(repositoryId, bookmarkId, filePath, MAX_DISPLAY_BYTES)
      : null;
  const { data: initial, error, isLoading } = useFileContent(initialUrl);

  const tooLarge =
    initial?.fileSize != null && initial.fileSize > MAX_FILE_SIZE;

  // Progressive remainder fetch
  const initialBytes = initial?.text
    ? new TextEncoder().encode(initial.text).byteLength
    : 0;
  const shouldLoadMore =
    initial?.truncated &&
    !tooLarge &&
    initial.fileSize &&
    initial.fileSize <= MAX_PROGRESSIVE_BYTES &&
    initialBytes < MAX_PROGRESSIVE_BYTES;

  const remainderUrl = shouldLoadMore
    ? buildUrl(
        repositoryId,
        bookmarkId,
        filePath,
        MAX_PROGRESSIVE_BYTES - initialBytes,
        initialBytes,
      )
    : null;
  const { data: remainder, isLoading: isLoadingMore } =
    useFileContent(remainderUrl);

  const content = tooLarge
    ? null
    : remainder
      ? initial!.text + remainder.text
      : (initial?.text ?? null);
  const fileSize = initial?.fileSize ?? null;
  const truncated = remainder
    ? remainder.truncated
    : (initial?.truncated ?? false);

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
        <div className="p-8 text-center text-muted-foreground">
          {error.message}
        </div>
      </div>
    );
  }

  if (tooLarge) {
    return (
      <div className="overflow-hidden rounded-lg border">
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <span className="text-sm">{fileName}</span>
        </div>
        <div className="flex flex-col items-center justify-center gap-3 p-8 text-muted-foreground">
          <p className="text-sm">
            File too large to display
            {fileSize ? ` (${formatBytes(fileSize)})` : ""}
          </p>
        </div>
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

  const contentByteSize = new TextEncoder().encode(content).byteLength;
  const hitProgressiveCap =
    !isLoadingMore &&
    truncated &&
    fileSize &&
    contentByteSize >= MAX_PROGRESSIVE_BYTES;

  const loadingMoreNotice =
    isLoadingMore && fileSize ? (
      <div className="border-b bg-blue-50 px-4 py-2 text-xs text-blue-800 dark:bg-blue-950/30 dark:text-blue-200">
        Loading more content... ({formatBytes(contentByteSize)} of{" "}
        {formatBytes(fileSize)})
      </div>
    ) : hitProgressiveCap ? (
      <div className="border-b bg-amber-50 px-4 py-2 text-xs text-amber-800 dark:bg-amber-950/30 dark:text-amber-200">
        Showing first {formatBytes(MAX_PROGRESSIVE_BYTES)} of{" "}
        {formatBytes(fileSize)} — file too large to display in full
      </div>
    ) : null;

  const isLargeFile = contentByteSize > MAX_DISPLAY_BYTES;

  if (isLargeFile) {
    const lines = content.split("\n");
    const ext = fileName.split(".").pop() ?? "";
    return (
      <div className="overflow-hidden rounded-lg border">
        {loadingMoreNotice}
        <VirtualFileViewer lines={lines} lang={ext} fileName={fileName} />
      </div>
    );
  }

  return (
    <div className="overflow-hidden rounded-lg border">
      {loadingMoreNotice}
      <File
        file={{
          name: fileName,
          contents: content,
          cacheKey: `${owner}/${repo}:${filePath}:${content.length}`,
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
