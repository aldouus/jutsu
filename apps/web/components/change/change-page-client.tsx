"use client";

import { PanelLeftIcon } from "lucide-react";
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
import { Button } from "@/components/ui/button";
import {
  Drawer,
  DrawerContent,
  DrawerHeader,
  DrawerTitle,
} from "@/components/ui/drawer";
import { useIsMobile } from "@/hooks/use-mobile";
import type { Bookmark, Change, FileStatus } from "@/lib/types/change";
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
  diffContents: Record<
    string,
    { oldContent?: string; newContent?: string; status?: string }
  >;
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
  const isMobile = useIsMobile();
  const [drawerOpen, setDrawerOpen] = useState(false);

  const files = useMemo(() => {
    const diffKeys = Object.keys(diffContents);
    if (diffKeys.length > 0) {
      return diffKeys.map((path) => ({
        path,
        status: (diffContents[path]?.status as FileStatus) ?? "modified",
      }));
    }
    return change.files;
  }, [diffContents, change.files]);

  const [selectedFile, setSelectedFile] = useState<string>(() => {
    if (typeof window !== "undefined") {
      const urlFile = new URLSearchParams(window.location.search).get("file");
      if (urlFile && files.some((f) => f.path === urlFile)) {
        return urlFile;
      }
    }
    return files[0]?.path ?? "";
  });

  const updateFileUrl = useCallback((path: string) => {
    const url = new URL(window.location.href);
    url.searchParams.set("file", path);
    // Use native replaceState to avoid triggering Next.js soft navigation.
    // The ?file= param is purely client-side state.
    History.prototype.replaceState.call(
      window.history,
      null,
      "",
      url.toString(),
    );
  }, []);

  const selectFile = useCallback(
    (path: string) => {
      setSelectedFile(path);
      updateFileUrl(path);
    },
    [updateFileUrl],
  );

  const handleSelectFile = useCallback(
    (path: string) => {
      selectFile(path);
      setDrawerOpen(false);
    },
    [selectFile],
  );

  const selectedFileDiff = useMemo(
    () => diffContents[selectedFile],
    [diffContents, selectedFile],
  );

  const fileIndex = useMemo(
    () => files.findIndex((f) => f.path === selectedFile),
    [files, selectedFile],
  );

  const hasPreviousFile = fileIndex > 0;
  const hasNextFile = fileIndex < files.length - 1;

  const handlePreviousFile = useCallback(() => {
    const currentIndex = files.findIndex((f) => f.path === selectedFile);
    if (currentIndex > 0) {
      const prevPath = files[currentIndex - 1]?.path;
      if (prevPath) selectFile(prevPath);
    }
  }, [files, selectedFile, selectFile]);

  const handleNextFile = useCallback(() => {
    const currentIndex = files.findIndex((f) => f.path === selectedFile);
    if (currentIndex < files.length - 1) {
      const nextPath = files[currentIndex + 1]?.path;
      if (nextPath) selectFile(nextPath);
    }
  }, [files, selectedFile, selectFile]);

  const repoPath = `${owner.username}/${repoName}`;

  useBottomBarLayout({
    left: (
      <>
        <HomeButton />
        <BackButton />
        {files.length > 1 && (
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
    <div className="mx-auto max-w-[1400px] px-4 py-4 md:px-6 md:py-8">
      <header className="mb-4 flex flex-wrap items-center gap-2 md:gap-3">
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
        className="flex flex-col overflow-hidden rounded-lg border md:flex-row"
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
                <div className="flex-1 overflow-auto">
                  <ChangeSidebar
                    change={change}
                    files={files}
                    owner={owner.username}
                    repo={repoName}
                    selectedFile={selectedFile}
                    onSelectFile={handleSelectFile}
                  />
                </div>
              </DrawerContent>
            </Drawer>
          </>
        ) : (
          <aside className="w-64 shrink-0 border-r bg-muted/20">
            <ChangeSidebar
              change={change}
              files={files}
              owner={owner.username}
              repo={repoName}
              selectedFile={selectedFile}
              onSelectFile={selectFile}
            />
          </aside>
        )}
        <main className="flex min-w-0 flex-1 flex-col overflow-hidden">
          {selectedFile && selectedFileDiff ? (
            <DiffViewer
              key={selectedFile}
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
