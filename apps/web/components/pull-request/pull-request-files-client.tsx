"use client";

import { useCallback, useEffect, useMemo, useState } from "react";
import {
  AuthButtons,
  FileNavigation,
  HomeButton,
  RepoButtons,
} from "@/components/layout/bottom-bar/items";
import { useBottomBarLayout } from "@/components/layout/bottom-bar/layout";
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
import { PullRequestDiffViewer } from "./pull-request-diff-viewer";
import { PullRequestFilesSidebar } from "./pull-request-files-sidebar";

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
  const [selectedFile, setSelectedFile] = useState(initialSelectedFilePath);
  const [selectedCommit, setSelectedCommit] = useState<string | null>(null);
  const [localComments, setLocalComments] = useState<ReviewComment[]>(comments);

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
      if (prevFile) {
        handleSelectFile(prevFile.path);
      }
    }
  }, [fileIndex, files, handleSelectFile]);

  const handleNextFile = useCallback(() => {
    if (fileIndex < files.length - 1) {
      const nextFile = files[fileIndex + 1];
      if (nextFile) {
        handleSelectFile(nextFile.path);
      }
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
    <PullRequestFilesSidebar
      owner={owner}
      repoName={repoName}
      pullRequest={pullRequest}
      files={files}
      commits={commits}
      selectedFile={selectedFile}
      onSelectFile={handleSelectFile}
      selectedCommit={selectedCommit}
      onSelectCommit={setSelectedCommit}
      canMerge={canMerge}
      onMerge={mergePullRequestAction}
      user={user}
    >
      <div className="flex flex-1 flex-col overflow-hidden">
        <div className="flex-1 overflow-hidden">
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
              fileStatus={selectedFileData.status}
              oldContent={selectedFileDiff.oldContent}
              newContent={selectedFileDiff.newContent}
              comments={fileComments}
              onAddComment={handleAddComment}
              onUpdateComment={handleUpdateComment}
              onDeleteComment={handleDeleteComment}
              onSubmitComment={handleSubmitComment}
              onSubmitEditComment={handleSubmitEditComment}
              onSubmitDeleteComment={handleSubmitDeleteComment}
              user={user}
            />
          ) : (
            <div className="flex h-full items-center justify-center text-muted-foreground">
              Select a file to view its diff
            </div>
          )}
        </div>
      </div>
    </PullRequestFilesSidebar>
  );
}
