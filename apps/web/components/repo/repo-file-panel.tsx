"use client";

import { File } from "@pierre/diffs/react";
import { BookOpen, FileIcon } from "lucide-react";
import { useCallback, useEffect, useRef, useState } from "react";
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
import { registerThemes } from "@/lib/diff-registry";
import { FileTree } from "./file-tree";

registerThemes();

interface FileItem {
  id: string;
  path: string;
  blob_id?: string;
}

interface RepoFilePanelProps {
  files: FileItem[];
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

// Module-level cache: content keyed by URL
const contentCache = new Map<string, string>();
const inflightRequests = new Map<string, Promise<string>>();

function buildContentUrl(
  blobId: string | undefined,
  repositoryId: string,
  bookmarkId: string,
  path: string,
): string {
  if (blobId) return `/api/blob/${blobId}/content`;
  const params = new URLSearchParams({
    repository_id: repositoryId,
    bookmark_id: bookmarkId,
    path,
  });
  return `/api/file-content?${params}`;
}

async function fetchFileContent(
  url: string,
  signal?: AbortSignal,
): Promise<string> {
  const cached = contentCache.get(url);
  if (cached !== undefined) return cached;

  const inflight = inflightRequests.get(url);
  if (inflight) return inflight;

  const request = fetch(url, { signal })
    .then(async (response) => {
      if (!response.ok) throw new Error("Failed to fetch file content");
      const text = await response.text();
      contentCache.set(url, text);
      inflightRequests.delete(url);
      return text;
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
  const url = buildContentUrl(blobId, repositoryId, bookmarkId, path);
  if (contentCache.has(url) || inflightRequests.has(url)) return;
  fetchFileContent(url).catch(() => {});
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
  const [error, setError] = useState<string | null>(null);
  const abortRef = useRef<AbortController | null>(null);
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
    );
    contentCache.set(url, readmeContent);
  }

  useEffect(() => {
    abortRef.current?.abort();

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

    const url = buildContentUrl(
      selectedFile?.blobId,
      repositoryId,
      bookmarkId,
      filePath,
    );

    // If cached, set synchronously — no loading flash
    const cached = contentCache.get(url);
    if (cached !== undefined) {
      setContent(cached);
      setIsLoading(false);
      setError(null);
      return;
    }

    setIsLoading(true);
    setError(null);

    const abortController = new AbortController();
    abortRef.current = abortController;

    fetchFileContent(url, abortController.signal)
      .then((text) => {
        if (!abortController.signal.aborted) {
          setContent(text);
          setIsLoading(false);
        }
      })
      .catch((e) => {
        if (e instanceof DOMException && e.name === "AbortError") return;
        setError(e instanceof Error ? e.message : "Failed to load file");
        setIsLoading(false);
      });

    return () => abortController.abort();
  }, [filePath, selectedFile?.blobId, repositoryId, bookmarkId, isImage]);

  if (!filePath) {
    return (
      <div className="flex h-full items-center justify-center text-muted-foreground">
        <p>Select a file to view its contents</p>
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
      ? `/api/blob/${selectedFile.blobId}/content?filename=${encodeURIComponent(fileName)}`
      : `/api/file-content?${new URLSearchParams({ repository_id: repositoryId, bookmark_id: bookmarkId, path: filePath })}`;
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

  return (
    <div className="flex h-full flex-col">
      <File
        file={{ name: fileName, contents: content }}
        options={{
          theme: {
            dark: "tokyo-night",
            light: "tokyo-night-light",
          },
        }}
      />
    </div>
  );
}

export function RepoFilePanel({
  files,
  owner,
  repo,
  repositoryId,
  bookmarkId,
  readmePath,
  readmeContent,
}: RepoFilePanelProps) {
  const [selectedFile, setSelectedFile] = useState<SelectedFile | null>(null);

  const handleFileSelect = useCallback((path: string, blobId?: string) => {
    setSelectedFile({ path, blobId });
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

  return (
    <div
      className="flex overflow-hidden rounded-lg border"
      style={{ height: "min(70vh, 700px)" }}
    >
      <aside className="flex w-64 shrink-0 flex-col border-r bg-muted/20">
        <ScrollArea className="flex-1">
          <FileTree
            files={files}
            owner={owner}
            repo={repo}
            selectedPath={selectedFile?.path}
            onFileSelect={handleFileSelect}
            onFileHover={handleFileHover}
          />
        </ScrollArea>
      </aside>
      <main className="flex min-w-0 flex-1 flex-col">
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
