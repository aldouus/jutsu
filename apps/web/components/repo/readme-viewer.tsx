"use client";

import { File } from "@pierre/diffs/react";
import { BookOpen } from "lucide-react";
import { useEffect, useState } from "react";
import { Markdown, type MarkdownRepoContext } from "@/components/ui/markdown";
import { Skeleton } from "@/components/ui/skeleton";
import { registerThemes } from "@/lib/diff-registry";

registerThemes();

interface ReadmeViewerProps {
  fileName: string;
  repositoryId: string;
  bookmarkId: string;
  initialContent?: string;
}

export function ReadmeViewer({
  fileName,
  repositoryId,
  bookmarkId,
  initialContent,
}: ReadmeViewerProps) {
  const [content, setContent] = useState<string | null>(initialContent ?? null);
  const [isLoading, setIsLoading] = useState(!initialContent);
  const [error, setError] = useState<string | null>(null);

  const isMarkdown = /\.md$/i.test(fileName);

  useEffect(() => {
    if (initialContent) return;

    async function fetchContent() {
      try {
        const params = new URLSearchParams({
          repository_id: repositoryId,
          bookmark_id: bookmarkId,
          path: fileName,
        });
        const response = await fetch(`/api/files/content?${params}`);
        if (!response.ok) {
          throw new Error("Failed to fetch README content");
        }
        const text = await response.text();
        setContent(text);
      } catch (e) {
        setError(e instanceof Error ? e.message : "Failed to load README");
      } finally {
        setIsLoading(false);
      }
    }

    fetchContent();
  }, [repositoryId, bookmarkId, fileName, initialContent]);

  if (isLoading) {
    return (
      <div className="mt-6 overflow-hidden rounded-lg border">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <BookOpen className="size-4 text-muted-foreground" />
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

  if (error || !content) {
    return null;
  }

  if (isMarkdown) {
    const repoContext: MarkdownRepoContext = {
      repositoryId,
      bookmarkId,
      basePath: fileName,
    };
    return (
      <div className="mt-6 overflow-hidden rounded-lg border">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <BookOpen className="size-4 text-muted-foreground" />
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

  return (
    <div className="mt-6 overflow-hidden rounded-lg border">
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
