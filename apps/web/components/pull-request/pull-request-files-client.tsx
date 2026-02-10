"use client";

import { PanelBottomIcon, PanelLeftIcon } from "lucide-react";
import {
  type ReactNode,
  useCallback,
  useEffect,
  useMemo,
  useState,
} from "react";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import {
  AuthButtons,
  BackButton,
  FileNavigation,
  HomeButton,
} from "@/components/layout/bottom-bar/items";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
import { Button } from "@/components/ui/button";
import { useIsMobile } from "@/hooks/use-mobile";
import { registerThemes } from "@/lib/diff-registry";
import type { ChangedFile } from "@/lib/types/change";
import type {
  CreateReviewCommentInput,
  DeleteReviewCommentInput,
  PullRequest,
  PullRequestCommit,
  ReviewComment,
  UpdateReviewCommentInput,
} from "@/lib/types/pull-request";
import {
  createReviewCommentAction,
  deleteReviewCommentAction,
  mergePullRequestAction,
  updateReviewCommentAction,
} from "./actions";
import { PrFileBrowser } from "./pr-file-browser";
import { PullRequestDiffViewer } from "./pull-request-diff-viewer";
import { PullRequestPanel } from "./pull-request-panel";

registerThemes();

interface PullRequestFilesClientProps {
  owner: {
    username: string;
    avatarUrl?: string;
  };
  repoName: string;
  pullRequest: PullRequest;
  files: ChangedFile[];
  commits: PullRequestCommit[];
  comments: ReviewComment[];
  diffContents: Record<string, { oldContent?: string; newContent?: string }>;
  user?: {
    id: string;
    username: string;
    avatarUrl?: string;
  } | null;
  canMerge: boolean;
  selectedFilePath: string;
}

export function PullRequestFilesClient({
  owner,
  repoName,
  pullRequest,
  files,
  commits,
  comments,
  diffContents,
  user,
  canMerge,
  selectedFilePath: initialSelectedFilePath,
}: PullRequestFilesClientProps) {
  const isMobile = useIsMobile();
  const [selectedFile, setSelectedFile] = useState(initialSelectedFilePath);
  const [localComments, setLocalComments] = useState<ReviewComment[]>(comments);
  const [commentPanel, setCommentPanel] = useState<ReactNode>(null);
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const { setPanelContent, panelOpen, setPanelOpen } = useBottomBar();

  const basePath = `/${owner.username}/${repoName}/pulls/${pullRequest.number}/files`;

  const handleSelectFile = useCallback(
    (path: string) => {
      setSelectedFile(path);
      window.history.pushState(null, "", `${basePath}/${path}`);
    },
    [basePath],
  );

  useEffect(() => {
    const handlePopState = () => {
      const pathParts = window.location.pathname.split("/files/");
      const filePath = pathParts[1];
      if (filePath && files.some((f) => f.path === filePath)) {
        setSelectedFile(filePath);
      }
    };
    window.addEventListener("popstate", handlePopState);
    return () => window.removeEventListener("popstate", handlePopState);
  }, [files]);

  const selectedFileData = useMemo(
    () => files.find((f) => f.path === selectedFile),
    [files, selectedFile],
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
    if (fileIndex > 0) {
      const prevFile = files[fileIndex - 1];
      if (prevFile) handleSelectFile(prevFile.path);
    }
  }, [fileIndex, files, handleSelectFile]);

  const handleNextFile = useCallback(() => {
    if (fileIndex < files.length - 1) {
      const nextFile = files[fileIndex + 1];
      if (nextFile) handleSelectFile(nextFile.path);
    }
  }, [fileIndex, files, handleSelectFile]);

  const handleAddComment = useCallback((comment: ReviewComment) => {
    setLocalComments((prev) => [...prev, comment]);
  }, []);

  const handleUpdateComment = useCallback((comment: ReviewComment) => {
    setLocalComments((prev) =>
      prev.map((c) => (c.id === comment.id ? comment : c)),
    );
  }, []);

  const handleDeleteComment = useCallback((commentId: string) => {
    setLocalComments((prev) => prev.filter((c) => c.id !== commentId));
  }, []);

  const handleSubmitComment = useCallback(
    async (input: CreateReviewCommentInput) => {
      return createReviewCommentAction({
        ...input,
        pull_request_id: pullRequest.id,
      });
    },
    [pullRequest.id],
  );

  const handleSubmitEditComment = useCallback(
    async (
      input: UpdateReviewCommentInput,
    ): Promise<{
      success: boolean;
      comment?: ReviewComment;
      error?: string;
    }> => {
      return updateReviewCommentAction(input);
    },
    [],
  );

  const handleSubmitDeleteComment = useCallback(
    async (
      input: DeleteReviewCommentInput,
    ): Promise<{ success: boolean; error?: string }> => {
      return deleteReviewCommentAction(input);
    },
    [],
  );

  const fileComments = useMemo(
    () => localComments.filter((c) => c.filePath === selectedFile),
    [localComments, selectedFile],
  );

  // On mobile, use the bottom bar panel for file navigation
  const togglePanel = useCallback(() => {
    setPanelOpen(!panelOpen);
  }, [panelOpen, setPanelOpen]);

  // Comment panel takes priority over file panel; auto-open drawer for comments
  useEffect(() => {
    if (commentPanel) {
      setPanelContent(commentPanel);
      setPanelOpen(true);
    } else if (isMobile) {
      setPanelContent(
        <PullRequestPanel
          owner={owner}
          repoName={repoName}
          pullRequest={pullRequest}
          files={files}
          commits={commits}
          selectedFile={selectedFile}
          onSelectFile={handleSelectFile}
          canMerge={canMerge}
          onMerge={mergePullRequestAction}
        />,
      );
    } else {
      setPanelContent(null);
    }

    return () => {
      setPanelContent(null);
    };
  }, [
    commentPanel,
    isMobile,
    owner,
    repoName,
    pullRequest,
    files,
    commits,
    selectedFile,
    handleSelectFile,
    canMerge,
    setPanelContent,
    setPanelOpen,
  ]);

  useBottomBarLayout({
    left: (
      <>
        <HomeButton />
        <BackButton />
        <FileNavigation
          onPrevious={handlePreviousFile}
          onNext={handleNextFile}
          hasPrevious={hasPreviousFile}
          hasNext={hasNextFile}
        />
      </>
    ),
    center: isMobile ? (
      <Button
        key="panel-toggle"
        variant="ghost"
        size="sm"
        onClick={togglePanel}
      >
        <PanelBottomIcon className="size-4" />
        <span className="hidden sm:inline">Files</span>
      </Button>
    ) : (
      <Button
        key="sidebar-toggle"
        variant="ghost"
        size="sm"
        onClick={() => setSidebarOpen(!sidebarOpen)}
      >
        <PanelLeftIcon className="size-4" />
        <span className="hidden sm:inline">Files</span>
      </Button>
    ),
    right: <AuthButtons user={user} />,
  });

  const diffViewer = (
    <div className="flex flex-1 flex-col overflow-hidden">
      {files.length === 0 ? (
        <div className="flex h-full flex-col items-center justify-center gap-2 text-muted-foreground">
          <p>No files to display</p>
          <p className="text-sm">
            This pull request has no changed files or the diff could not be
            loaded.
          </p>
        </div>
      ) : selectedFileData && selectedFileDiff ? (
        <PullRequestDiffViewer
          key={selectedFile}
          filePath={selectedFile}
          oldContent={selectedFileDiff.oldContent}
          newContent={selectedFileDiff.newContent}
          comments={fileComments}
          onAddComment={handleAddComment}
          onUpdateComment={handleUpdateComment}
          onDeleteComment={handleDeleteComment}
          onSubmitComment={handleSubmitComment}
          onSubmitEditComment={handleSubmitEditComment}
          onSubmitDeleteComment={handleSubmitDeleteComment}
          onCommentPanelChange={setCommentPanel}
          user={user}
        />
      ) : (
        <div className="flex h-full items-center justify-center text-muted-foreground">
          Select a file to view its diff
        </div>
      )}
    </div>
  );

  // Desktop: full screen sidebar + diff viewer
  if (!isMobile) {
    return (
      <div className="flex h-[calc(100vh-3rem)] overflow-hidden">
        {sidebarOpen && (
          <PrFileBrowser
            pullRequest={pullRequest}
            files={files}
            commits={commits}
            selectedFile={selectedFile}
            onSelectFile={handleSelectFile}
            canMerge={canMerge}
            onMerge={mergePullRequestAction}
            owner={owner}
            repoName={repoName}
          />
        )}
        <div className="flex min-w-0 flex-1 flex-col overflow-hidden">
          {diffViewer}
        </div>
      </div>
    );
  }

  // Mobile: just the diff viewer, files in bottom bar panel
  return (
    <div className="flex h-[calc(100vh-3rem)] flex-col overflow-hidden">
      {diffViewer}
    </div>
  );
}
