"use client";

import { File } from "@pierre/diffs/react";
import { RegistryContext } from "@effect-atom/atom-react/RegistryContext";
import dynamic from "next/dynamic";
import { BookOpen, FileIcon, PanelLeftIcon } from "lucide-react";
import { useCallback, useContext, useEffect, useRef, useState } from "react";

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
import {
  fileContentAtom,
  preloadFileContent,
  useFileContent,
} from "@/hooks/use-file-content";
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
  const filePath = selectedFile?.path ?? readmePath;
  const isReadme = !selectedFile && !!readmePath;
  const isMarkdown = filePath ? /\.md$/i.test(filePath) : false;
  const isImage = filePath ? IMAGE_RE.test(filePath) : false;
  const fileName = filePath?.split("/").pop() ?? "";

  // Skip fetch when we have server-provided README content
  const skipFetch = isReadme && !!readmeContent;

  // Initial chunk fetch
  const initialUrl =
    filePath && !isImage && !skipFetch
      ? buildContentUrl(
          selectedFile?.blobId,
          repositoryId,
          bookmarkId,
          filePath,
          MAX_DISPLAY_BYTES,
        )
      : null;
  const { data: initial, error, isLoading } = useFileContent(initialUrl);

  // For README with server content, use that directly
  const initialData = skipFetch
    ? { text: readmeContent!, fileSize: null, truncated: false }
    : initial;

  const tooLarge =
    initialData?.fileSize != null && initialData.fileSize > MAX_FILE_SIZE;

  // Progressive remainder fetch
  const initialBytes = initialData?.text
    ? new TextEncoder().encode(initialData.text).byteLength
    : 0;
  const shouldLoadMore =
    initialData?.truncated &&
    !tooLarge &&
    initialData.fileSize &&
    initialData.fileSize <= MAX_PROGRESSIVE_BYTES &&
    initialBytes < MAX_PROGRESSIVE_BYTES;

  const remainderUrl =
    shouldLoadMore && filePath
      ? buildContentUrl(
          selectedFile?.blobId,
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
      ? initialData!.text + remainder.text
      : (initialData?.text ?? null);
  const fileSize = initialData?.fileSize ?? null;
  const truncated = remainder
    ? remainder.truncated
    : (initialData?.truncated ?? false);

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
          {error.message}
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

  const isLargeFile =
    new TextEncoder().encode(content).byteLength > MAX_DISPLAY_BYTES;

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
  const registry = useContext(RegistryContext);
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
      if (IMAGE_RE.test(path)) return;
      const url = buildContentUrl(
        blobId,
        repositoryId,
        bookmarkId,
        path,
        MAX_DISPLAY_BYTES,
      );
      preloadFileContent(url, registry);
    },
    [repositoryId, bookmarkId, registry],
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
