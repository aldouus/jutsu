"use client";

import { useCallback, useMemo, useState } from "react";
import {
  AuthButtons,
  FileNavigation,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { SidebarInset, SidebarProvider } from "@/components/ui/sidebar";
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
        <FileNavigation
          onPrevious={handlePreviousFile}
          onNext={handleNextFile}
          hasPrevious={hasPreviousFile}
          hasNext={hasNextFile}
        />
        <RepoButtons repoPath={repoPath} />
      </>
    ),
    right: <AuthButtons user={user} />,
  });

  return (
    <SidebarProvider>
      <ChangeSidebar
        owner={owner}
        repoName={repoName}
        change={change}
        selectedFile={selectedFile}
        onSelectFile={setSelectedFile}
      />

      <SidebarInset className="h-screen overflow-hidden">
        <div className="flex h-full flex-col">
          <BookmarkSelector
            bookmarks={bookmarks}
            currentBookmark={currentBookmark}
            owner={owner.username}
            repo={repoName}
            changeId={change.changeId}
          />

          <div className="flex-1 overflow-hidden">
            {selectedFileData && selectedFileDiff ? (
              <DiffViewer
                filePath={selectedFile}
                fileStatus={selectedFileData.status}
                oldContent={selectedFileDiff.oldContent}
                newContent={selectedFileDiff.newContent}
              />
            ) : (
              <div className="flex h-full items-center justify-center text-muted-foreground">
                Select a file to view its diff
              </div>
            )}
          </div>
        </div>
      </SidebarInset>
    </SidebarProvider>
  );
}
