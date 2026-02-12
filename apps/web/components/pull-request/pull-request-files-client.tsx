"use client";

import {
  ChevronDownIcon,
  GitMergeIcon,
  PanelBottomIcon,
  PanelLeftIcon,
} from "lucide-react";
import {
  type ReactNode,
  useCallback,
  useEffect,
  useMemo,
  useState,
  useTransition,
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
import {
  Menu,
  MenuGroup,
  MenuGroupLabel,
  MenuPopup,
  MenuRadioGroup,
  MenuRadioItem,
  MenuSeparator,
  MenuTrigger,
} from "@/components/ui/menu";
import { toastManager } from "@/components/ui/toast";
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
  type MergePullRequestContext,
  mergePullRequestAction,
  updateReviewCommentAction,
} from "./actions";
import { PrFileBrowser, StatusBadge } from "./pr-file-browser";
import { PullRequestDiffViewer } from "./pull-request-diff-viewer";
import { PullRequestPanel } from "./pull-request-panel";

registerThemes();

type MergeStrategy = "merge" | "rebase" | "squash";

const MERGE_STRATEGIES: {
  value: MergeStrategy;
  label: string;
  description: string;
}[] = [
  { value: "rebase", label: "Rebase", description: "Replays commits linearly" },
  { value: "merge", label: "Merge", description: "Creates a merge commit" },
  { value: "squash", label: "Squash", description: "Combines into one commit" },
];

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
  const [strategy, setStrategy] = useState<MergeStrategy>("rebase");
  const [isMergePending, startMergeTransition] = useTransition();

  const basePath = `/${owner.username}/${repoName}/pulls/${pullRequest.number}/files`;

  const isMerged = pullRequest.status === "merged";
  const isClosed = pullRequest.status === "closed";
  const canPerformMerge = canMerge && !isMerged && !isClosed;

  const handleMerge = useCallback(() => {
    const prNumber = pullRequest.number;
    if (prNumber == null) return;
    startMergeTransition(async () => {
      const result = await mergePullRequestAction(pullRequest.id, strategy, {
        username: owner.username,
        repo: repoName,
        prNumber,
      } as MergePullRequestContext);
      if (result.error) {
        toastManager.add({ title: result.error, type: "error" });
      }
    });
  }, [pullRequest.id, pullRequest.number, strategy, owner.username, repoName]);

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

  const togglePanel = useCallback(() => {
    setPanelOpen(!panelOpen);
  }, [panelOpen, setPanelOpen]);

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

  const mergeControls = canPerformMerge ? (
    <div className="flex items-center gap-1">
      <Button
        size="sm"
        onClick={handleMerge}
        disabled={isMergePending}
      >
        <GitMergeIcon className="size-3.5" />
        <span>{isMergePending ? "Merging..." : "Merge"}</span>
      </Button>
      <Menu>
        <MenuTrigger
          render={
            <Button size="icon-sm" variant="outline" disabled={isMergePending}>
              <ChevronDownIcon className="size-3.5" />
            </Button>
          }
        />
        <MenuPopup side="top" align="end">
          <MenuGroup>
            <MenuGroupLabel>Merge Strategy</MenuGroupLabel>
            <MenuSeparator />
            <MenuRadioGroup
              value={strategy}
              onValueChange={(v) => setStrategy(v as MergeStrategy)}
            >
              {MERGE_STRATEGIES.map((s) => (
                <MenuRadioItem key={s.value} value={s.value}>
                  <div className="flex flex-col">
                    <span>{s.label}</span>
                    <span className="text-xs text-muted-foreground">
                      {s.description}
                    </span>
                  </div>
                </MenuRadioItem>
              ))}
            </MenuRadioGroup>
          </MenuGroup>
        </MenuPopup>
      </Menu>
    </div>
  ) : null;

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
      <div className="flex items-center gap-2">
        <Button
          key="sidebar-toggle"
          variant="ghost"
          size="sm"
          onClick={() => setSidebarOpen((prev) => !prev)}
        >
          <PanelLeftIcon className="size-4" />
          <span className="hidden sm:inline">Files</span>
        </Button>
        {mergeControls}
      </div>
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

  if (isMobile) {
    return (
      <div className="mx-auto max-w-[1400px] px-4 py-4">
        <div className="mb-3 rounded-lg border">
          <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
            <StatusBadge status={pullRequest.status} />
            {pullRequest.number != null && (
              <span className="font-mono text-muted-foreground text-xs">
                #{pullRequest.number}
              </span>
            )}
            <span className="min-w-0 truncate font-medium text-sm">
              {pullRequest.title}
            </span>
          </div>
        </div>
        <div
          className="overflow-hidden rounded-lg border"
          style={{ height: "min(70vh, 700px)" }}
        >
          {diffViewer}
        </div>
      </div>
    );
  }

  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <div className="mb-4 rounded-lg border">
        <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-3">
          <StatusBadge status={pullRequest.status} />
          {pullRequest.number != null && (
            <span className="font-mono text-muted-foreground text-xs">
              #{pullRequest.number}
            </span>
          )}
          <span className="min-w-0 truncate font-medium text-sm">
            {pullRequest.title}
          </span>
          <span className="ml-auto text-xs text-muted-foreground">
            {commits.length} commit{commits.length !== 1 ? "s" : ""} &middot;{" "}
            {files.length} file{files.length !== 1 ? "s" : ""}
          </span>
        </div>
      </div>

      <div
        className="flex overflow-hidden rounded-lg border"
        style={{ height: "min(70vh, 700px)" }}
      >
        {sidebarOpen && (
          <aside className="w-64 shrink-0 border-r bg-muted/20">
            <PrFileBrowser
              files={files}
              selectedFile={selectedFile}
              onSelectFile={handleSelectFile}
            />
          </aside>
        )}
        <main className="flex min-w-0 flex-1 flex-col overflow-hidden">
          {diffViewer}
        </main>
      </div>
    </div>
  );
}
