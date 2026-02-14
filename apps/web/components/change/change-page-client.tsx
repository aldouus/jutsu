"use client";

import Link from "next/link";
import { useCallback, useMemo, useState } from "react";
import {
  AuthButtons,
  BackButton,
  FileNavigation,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import type { Bookmark, Change } from "@/lib/types/change";
import { BookmarkSelector } from "./bookmark-selector";
import { ChangeSidebar } from "./change-sidebar";
import { DiffViewer } from "./diff-viewer";

interface ChangePageClientProps {
  owner: {
    username: string;
    avatarUrl?: string;
  };
  repoName: string;
  change: Change;
  bookmarks: Bookmark[];
  currentBookmark?: string;
  user?: {
    id: string;
    username: string;
    avatarUrl?: string;
  } | null;
  diffContents: Record<string, { oldContent?: string; newContent?: string }>;
}

export function ChangePageClient({
  owner,
  repoName,
  change,
  bookmarks,
  currentBookmark,
  user,
  diffContents,
}: ChangePageClientProps) {
  const [selectedFile, setSelectedFile] = useState<string>(
    change.files[0]?.path ?? "",
  );

  const selectedFileData = useMemo(
    () => change.files.find((f) => f.path === selectedFile),
    [change.files, selectedFile],
  );

  const selectedFileDiff = useMemo(
    () => diffContents[selectedFile],
    [diffContents, selectedFile],
  );

  const fileIndex = useMemo(
    () => change.files.findIndex((f) => f.path === selectedFile),
    [change.files, selectedFile],
  );

  const hasPreviousFile = fileIndex > 0;
  const hasNextFile = fileIndex < change.files.length - 1;

  const handlePreviousFile = useCallback(() => {
    setSelectedFile((currentPath) => {
      const currentIndex = change.files.findIndex(
        (f) => f.path === currentPath,
      );
      if (currentIndex > 0) {
        const prevFile = change.files[currentIndex - 1];
        return prevFile?.path ?? currentPath;
      }
      return currentPath;
    });
  }, [change.files]);

  const handleNextFile = useCallback(() => {
    setSelectedFile((currentPath) => {
      const currentIndex = change.files.findIndex(
        (f) => f.path === currentPath,
      );
      if (currentIndex < change.files.length - 1) {
        const nextFile = change.files[currentIndex + 1];
        return nextFile?.path ?? currentPath;
      }
      return currentPath;
    });
  }, [change.files]);

  const repoPath = `${owner.username}/${repoName}`;

  useBottomBarLayout({
    left: (
      <>
        <HomeButton />
        <BackButton />
        {change.files.length > 1 && (
          <FileNavigation
            onPrevious={handlePreviousFile}
            onNext={handleNextFile}
            hasPrevious={hasPreviousFile}
            hasNext={hasNextFile}
          />
        )}
        <RepoButtons repoPath={repoPath} />
      </>
    ),
    right: <AuthButtons user={user} />,
  });

  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <header className="mb-4 flex items-center gap-3">
        <Link
          href={`/${owner.username}/${repoName}`}
          className="flex items-center gap-2 text-muted-foreground text-sm hover:text-foreground"
        >
          <Avatar className="size-5">
            {owner.avatarUrl && <AvatarImage src={owner.avatarUrl} />}
            <AvatarFallback className="text-xs">
              {owner.username.slice(0, 2).toUpperCase()}
            </AvatarFallback>
          </Avatar>
          <span>
            {owner.username}/{repoName}
          </span>
        </Link>
        <span className="text-muted-foreground/50">/</span>
        <BookmarkSelector
          bookmarks={bookmarks}
          currentBookmark={currentBookmark}
          owner={owner.username}
          repo={repoName}
          changeId={change.changeId}
        />
      </header>

      <div
        className="flex overflow-hidden rounded-lg border"
        style={{ height: "min(70vh, 700px)" }}
      >
        <aside className="w-64 shrink-0 border-r bg-muted/20">
          <ChangeSidebar
            change={change}
            owner={owner.username}
            repo={repoName}
            selectedFile={selectedFile}
            onSelectFile={setSelectedFile}
          />
        </aside>
        <main className="flex min-w-0 flex-1 flex-col overflow-hidden">
          {selectedFileData && selectedFileDiff ? (
            <DiffViewer
              filePath={selectedFile}
              oldContent={selectedFileDiff.oldContent}
              newContent={selectedFileDiff.newContent}
            />
          ) : (
            <div className="flex h-full items-center justify-center text-muted-foreground">
              Select a file to view its diff
            </div>
          )}
        </main>
      </div>
    </div>
  );
}
