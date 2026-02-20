"use client";

import { File } from "@pierre/diffs/react";
import dynamic from "next/dynamic";
import { BookOpen, FileIcon, PanelLeftIcon } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";

const VirtualFileViewer = dynamic(() => import("./virtual-file-viewer"), {
  ssr: false,
});
import { Button } from "@/components/ui/button";
import {
  Drawer,
  DrawerContent,
  DrawerHeader,
  DrawerTitle,
} from "@/components/ui/drawer";
import {
  Empty,
  EmptyDescription,
  EmptyHeader,
  EmptyMedia,
  EmptyTitle,
} from "@/components/ui/empty";
import { Markdown, type MarkdownRepoContext } from "@/components/ui/markdown";
import { ScrollArea } from "@/components/ui/scroll-area";
import { Skeleton } from "@/components/ui/skeleton";
import { useIsMobile } from "@/hooks/use-mobile";
import { registerThemes } from "@/lib/diff-registry";
import { FileTree } from "./file-tree";

registerThemes();

interface FileItem {
  id: string;
  path: string;
  blob_id?: string;
}

export interface TreeEntry {
  name: string;
  path: string;
  type: "blob" | "tree" | string;
}

interface RepoFilePanelProps {
  files: FileItem[];
  treeEntries?: TreeEntry[];
  owner: string;
  repo: string;
  repositoryId: string;
  bookmarkId: string;
  readmePath?: string;
  readmeContent?: string;
}

interface SelectedFile {
  path: string;
  blobId?: string;
}

const IMAGE_RE = /\.(png|jpg|jpeg|gif|svg|webp|ico)$/i;

const MAX_DISPLAY_BYTES = 524_288; // 512 KB
const MAX_PROGRESSIVE_BYTES = 5_242_880; // 5 MB — stop loading beyond this
const MAX_FILE_SIZE = 10_485_760; // 10 MB — don't load at all beyond this

interface FetchResult {
  content: string;
  fileSize: number | null;
  truncated: boolean;
}

// Module-level cache: content keyed by URL
const contentCache = new Map<string, FetchResult>();
const inflightRequests = new Map<string, Promise<FetchResult>>();

function buildContentUrl(
  blobId: string | undefined,
  repositoryId: string,
  bookmarkId: string,
  path: string,
  maxBytes?: number,
  offset?: number,
): string {
  if (blobId) {
    if (!maxBytes && !offset) return `/api/blobs/${blobId}/content`;
    const params = new URLSearchParams();
    if (maxBytes) params.set("max_bytes", String(maxBytes));
    if (offset) params.set("offset", String(offset));
    return `/api/blobs/${blobId}/content?${params}`;
  }
  const params = new URLSearchParams({
    repository_id: repositoryId,
    bookmark_id: bookmarkId,
    path,
  });
  if (maxBytes) params.set("max_bytes", String(maxBytes));
  if (offset) params.set("offset", String(offset));
  return `/api/files/content?${params}`;
}

async function fetchFileContent(
  url: string,
  signal?: AbortSignal,
): Promise<FetchResult> {
  const cached = contentCache.get(url);
  if (cached !== undefined) return cached;

  const inflight = inflightRequests.get(url);
  if (inflight) return inflight;

  const request = fetch(url, { signal })
    .then(async (response) => {
      if (!response.ok) throw new Error("Failed to fetch file content");
      const text = await response.text();
      const fileSizeHeader = response.headers.get("X-File-Size");
      const result: FetchResult = {
        content: text,
        fileSize: fileSizeHeader ? Number.parseInt(fileSizeHeader, 10) : null,
        truncated: response.headers.get("X-Content-Truncated") === "true",
      };
      contentCache.set(url, result);
      inflightRequests.delete(url);
      return result;
    })
    .catch((e) => {
      inflightRequests.delete(url);
      throw e;
    });

  inflightRequests.set(url, request);
  return request;
}

export function prefetchFileContent(
  blobId: string | undefined,
  repositoryId: string,
  bookmarkId: string,
  path: string,
): void {
  if (IMAGE_RE.test(path)) return;
  const url = buildContentUrl(
    blobId,
    repositoryId,
    bookmarkId,
    path,
    MAX_DISPLAY_BYTES,
  );
  if (contentCache.has(url) || inflightRequests.has(url)) return;
  fetchFileContent(url).catch(() => {});
}

function formatBytes(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  const kb = bytes / 1024;
  if (kb < 1024) return `${Math.round(kb)} KB`;
  const mb = kb / 1024;
  return `${mb.toFixed(1)} MB`;
}

function FileContentPanel({
  selectedFile,
  repositoryId,
  bookmarkId,
  readmePath,
  readmeContent,
}: {
  selectedFile: SelectedFile | null;
  repositoryId: string;
  bookmarkId: string;
  readmePath?: string;
  readmeContent?: string;
}) {
  const [content, setContent] = useState<string | null>(readmeContent ?? null);
  const [isLoading, setIsLoading] = useState(false);
  const [isLoadingMore, setIsLoadingMore] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [fileSize, setFileSize] = useState<number | null>(null);
  const [truncated, setTruncated] = useState(false);
  const [tooLarge, setTooLarge] = useState(false);
  const abortRef = useRef<AbortController | null>(null);
  const chunkAbortRef = useRef<AbortController | null>(null);
  const initializedRef = useRef(false);

  const filePath = selectedFile?.path ?? readmePath;
  const isReadme = !selectedFile && !!readmePath;
  const isMarkdown = filePath ? /\.md$/i.test(filePath) : false;
  const isImage = filePath ? IMAGE_RE.test(filePath) : false;
  const fileName = filePath?.split("/").pop() ?? "";

  // Seed the module-level cache with server-fetched README content
  if (!initializedRef.current && readmeContent && readmePath) {
    initializedRef.current = true;
    const url = buildContentUrl(
      undefined,
      repositoryId,
      bookmarkId,
      readmePath,
      MAX_DISPLAY_BYTES,
    );
    contentCache.set(url, {
      content: readmeContent,
      fileSize: null,
      truncated: false,
    });
  }

  useEffect(() => {
    abortRef.current?.abort();
    chunkAbortRef.current?.abort();
    setTruncated(false);
    setTooLarge(false);
    setIsLoadingMore(false);
    setFileSize(null);

    if (!filePath) {
      setContent(null);
      setIsLoading(false);
      setError(null);
      return;
    }

    if (isImage) {
      setContent(null);
      setIsLoading(false);
      setError(null);
      return;
    }

    const maxBytes = isReadme ? MAX_DISPLAY_BYTES : MAX_DISPLAY_BYTES;
    const url = buildContentUrl(
      selectedFile?.blobId,
      repositoryId,
      bookmarkId,
      filePath,
      maxBytes,
    );

    // If cached, set synchronously — no loading flash
    const cached = contentCache.get(url);
    if (cached !== undefined) {
      if (cached.fileSize && cached.fileSize > MAX_FILE_SIZE) {
        setTooLarge(true);
        setFileSize(cached.fileSize);
        setContent(null);
      } else {
        setContent(cached.content);
        setFileSize(cached.fileSize);
        setTruncated(cached.truncated);
      }
      setIsLoading(false);
      setError(null);
      return;
    }

    setIsLoading(true);
    setError(null);

    const abortController = new AbortController();
    abortRef.current = abortController;

    fetchFileContent(url, abortController.signal)
      .then((result) => {
        if (abortController.signal.aborted) return;
        if (result.fileSize && result.fileSize > MAX_FILE_SIZE) {
          setTooLarge(true);
          setFileSize(result.fileSize);
          setContent(null);
        } else {
          setContent(result.content);
          setFileSize(result.fileSize);
          setTruncated(result.truncated);
        }
        setIsLoading(false);
      })
      .catch((e) => {
        if (e instanceof DOMException && e.name === "AbortError") return;
        setError(e instanceof Error ? e.message : "Failed to load file");
        setIsLoading(false);
      });

    return () => abortController.abort();
  }, [
    filePath,
    selectedFile?.blobId,
    repositoryId,
    bookmarkId,
    isImage,
    isReadme,
  ]);

  // Single follow-up fetch for the remainder after initial truncated fetch
  useEffect(() => {
    if (!truncated || !content || !fileSize || !filePath || isImage) return;
    if (fileSize > MAX_PROGRESSIVE_BYTES) return;

    chunkAbortRef.current?.abort();
    const abortController = new AbortController();
    chunkAbortRef.current = abortController;

    const currentOffset = new TextEncoder().encode(content).byteLength;
    if (currentOffset >= fileSize || currentOffset >= MAX_PROGRESSIVE_BYTES)
      return;

    setIsLoadingMore(true);

    const remainderUrl = buildContentUrl(
      selectedFile?.blobId,
      repositoryId,
      bookmarkId,
      filePath,
      MAX_PROGRESSIVE_BYTES - currentOffset,
      currentOffset,
    );

    fetch(remainderUrl, { signal: abortController.signal })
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
  }, [
    truncated && content !== null,
    fileSize,
    filePath,
    isImage,
    selectedFile?.blobId,
    repositoryId,
    bookmarkId,
  ]);

  if (!filePath) {
    return (
      <div className="flex h-full items-center justify-center text-muted-foreground">
        <p>Select a file to view its contents</p>
      </div>
    );
  }

  if (tooLarge) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <span className="font-medium text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 flex-col items-center justify-center gap-3 p-8 text-muted-foreground">
          <p className="text-sm">
            File too large to display
            {fileSize ? ` (${formatBytes(fileSize)})` : ""}
          </p>
        </div>
      </div>
    );
  }

  if (isLoading) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          {isReadme && <BookOpen className="size-4 text-muted-foreground" />}
          <span className="font-medium text-sm">{fileName}</span>
        </div>
        <div className="p-4">
          <Skeleton className="mb-3 h-6 w-48" />
          <Skeleton className="mb-2 h-4 w-full" />
          <Skeleton className="mb-2 h-4 w-5/6" />
          <Skeleton className="mb-2 h-4 w-4/5" />
          <Skeleton className="mb-2 h-4 w-3/4" />
        </div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <span className="font-medium text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          {error}
        </div>
      </div>
    );
  }

  if (isImage) {
    const imageUrl = selectedFile?.blobId
      ? `/api/blobs/${selectedFile.blobId}/content?filename=${encodeURIComponent(fileName)}`
      : `/api/files/content?${new URLSearchParams({ repository_id: repositoryId, bookmark_id: bookmarkId, path: filePath })}`;
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <span className="font-medium text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 items-center justify-center p-8">
          {/* biome-ignore lint/performance/noImgElement: dynamic API-proxied images */}
          <img
            src={imageUrl}
            alt={fileName}
            className="max-h-full max-w-full object-contain"
          />
        </div>
      </div>
    );
  }

  const contentByteSize = content
    ? new TextEncoder().encode(content).byteLength
    : 0;
  const hitProgressiveCap =
    !isLoadingMore &&
    truncated &&
    fileSize &&
    contentByteSize >= MAX_PROGRESSIVE_BYTES;

  const truncationNotice =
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

  if (isMarkdown && content) {
    const repoContext: MarkdownRepoContext = {
      repositoryId,
      bookmarkId,
      basePath: filePath,
    };
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          {isReadme && <BookOpen className="size-4 text-muted-foreground" />}
          <span className="font-medium text-sm">{fileName}</span>
        </div>
        {truncationNotice}
        <div className="p-4">
          <Markdown className="text-sm" repoContext={repoContext}>
            {content}
          </Markdown>
        </div>
      </div>
    );
  }

  if (!content) {
    return (
      <div className="flex h-full flex-col">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <span className="font-medium text-sm">{fileName}</span>
        </div>
        <div className="flex flex-1 items-center justify-center p-8 text-muted-foreground">
          Binary file cannot be displayed
        </div>
      </div>
    );
  }

  const isLargeFile = new TextEncoder().encode(content).byteLength > MAX_DISPLAY_BYTES;

  if (isLargeFile) {
    const lines = content.split("\n");
    const ext = fileName.split(".").pop() ?? "";
    return (
      <div className="flex h-full flex-col">
        {truncationNotice}
        <VirtualFileViewer lines={lines} lang={ext} fileName={fileName} />
      </div>
    );
  }

  return (
    <div className="flex h-full flex-col">
      {truncationNotice}
      <File
        file={{
          name: fileName,
          contents: content,
          cacheKey: `${selectedFile?.blobId ?? `${repositoryId}:${filePath}`}:${content.length}`,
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

export function RepoFilePanel({
  files,
  treeEntries,
  owner,
  repo,
  repositoryId,
  bookmarkId,
  readmePath,
  readmeContent,
}: RepoFilePanelProps) {
  const isMobile = useIsMobile();
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [selectedFile, setSelectedFile] = useState<SelectedFile | null>(() => {
    if (typeof window === "undefined") return null;
    const params = new URLSearchParams(window.location.search);
    const filePath = params.get("file");
    return filePath ? { path: filePath } : null;
  });

  const mainRef = useRef<HTMLElement>(null);

  // Sync URL when selected file changes
  useEffect(() => {
    const url = new URL(window.location.href);
    if (selectedFile) {
      url.searchParams.set("file", selectedFile.path);
    } else {
      url.searchParams.delete("file");
    }
    window.history.replaceState(null, "", url.toString());
  }, [selectedFile]);

  // Reset scroll position when file changes
  useEffect(() => {
    const viewport = mainRef.current?.querySelector(
      "[data-slot='scroll-area-viewport']",
    );
    viewport?.scrollTo(0, 0);
  }, [selectedFile]);

  const handleFileSelect = useCallback((path: string, blobId?: string) => {
    setSelectedFile({ path, blobId });
    setDrawerOpen(false);
  }, []);

  const handleFileHover = useCallback(
    (path: string, blobId?: string) => {
      prefetchFileContent(blobId, repositoryId, bookmarkId, path);
    },
    [repositoryId, bookmarkId],
  );

  if (files.length === 0) {
    return (
      <Empty>
        <EmptyHeader>
          <EmptyMedia variant="icon">
            <FileIcon />
          </EmptyMedia>
          <EmptyTitle>No files</EmptyTitle>
          <EmptyDescription>
            This repository doesn't have any files yet.
          </EmptyDescription>
        </EmptyHeader>
      </Empty>
    );
  }

  const fileTree = (
    <FileTree
      files={files}
      treeEntries={treeEntries}
      repositoryId={repositoryId}
      bookmarkId={bookmarkId}
      owner={owner}
      repo={repo}
      selectedPath={selectedFile?.path}
      onFileSelect={handleFileSelect}
      onFileHover={handleFileHover}
    />
  );

  return (
    <div
      className="flex flex-col overflow-hidden md:flex-row"
      style={{ height: "min(70vh, 700px)" }}
    >
      {isMobile ? (
        <>
          <div className="flex items-center border-b px-3 py-2">
            <Button
              variant="ghost"
              size="sm"
              onClick={() => setDrawerOpen(true)}
            >
              <PanelLeftIcon className="size-4" />
              Files
            </Button>
          </div>
          <Drawer
            direction="left"
            open={drawerOpen}
            onOpenChange={setDrawerOpen}
          >
            <DrawerContent showHandle={false}>
              <DrawerHeader>
                <DrawerTitle>Files</DrawerTitle>
              </DrawerHeader>
              <ScrollArea className="flex-1">{fileTree}</ScrollArea>
            </DrawerContent>
          </Drawer>
        </>
      ) : (
        <aside className="flex w-64 shrink-0 flex-col border-r bg-muted/20">
          <ScrollArea className="flex-1">{fileTree}</ScrollArea>
        </aside>
      )}
      <main ref={mainRef} className="flex min-w-0 flex-1 flex-col">
        <ScrollArea className="flex-1">
          <FileContentPanel
            selectedFile={selectedFile}
            repositoryId={repositoryId}
            bookmarkId={bookmarkId}
            readmePath={readmePath}
            readmeContent={readmeContent}
          />
        </ScrollArea>
      </main>
    </div>
  );
}
