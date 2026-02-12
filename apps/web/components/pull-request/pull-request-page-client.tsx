"use client";

import { ChevronDownIcon, GitMergeIcon } from "lucide-react";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import {
  useCallback,
  useEffect,
  useMemo,
  useState,
  useTransition,
} from "react";
import {
  AuthButtons,
  BackButton,
  FileNavigation,
  HomeButton,
  RepoButtons,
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
  type MergePullRequestContext,
  mergePullRequestAction,
} from "./actions";
import { PrFileBrowser, StatusBadge } from "./pr-file-browser";
import { PullRequestDiffViewer } from "./pull-request-diff-viewer";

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

interface PullRequestPageClientProps {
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
}

export function PullRequestPageClient({
  owner,
  repoName,
  pullRequest,
  files,
  commits,
  comments,
  diffContents,
  user,
  canMerge,
}: PullRequestPageClientProps) {
  const router = useRouter();
  const pathname = usePathname();
  const searchParams = useSearchParams();

  const fileFromUrl = searchParams.get("file");
  const initialFile =
    files.find((f) => f.path === fileFromUrl)?.path ?? files[0]?.path ?? "";

  const [selectedFile, setSelectedFile] = useState<string>(initialFile);
  const [localComments, setLocalComments] = useState<ReviewComment[]>(comments);
  const [strategy, setStrategy] = useState<MergeStrategy>("rebase");
  const [isMergePending, startMergeTransition] = useTransition();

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
      const params = new URLSearchParams(searchParams.toString());
      params.set("file", path);
      router.replace(`${pathname}?${params.toString()}`, { scroll: false });
    },
    [pathname, router, searchParams],
  );

  useEffect(() => {
    if (fileFromUrl && files.some((f) => f.path === fileFromUrl)) {
      setSelectedFile(fileFromUrl);
    }
  }, [fileFromUrl, files]);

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
    const currentIndex = files.findIndex((f) => f.path === selectedFile);
    if (currentIndex > 0) {
      const prevFile = files[currentIndex - 1];
      if (prevFile) {
        handleSelectFile(prevFile.path);
      }
    }
  }, [files, selectedFile, handleSelectFile]);

  const handleNextFile = useCallback(() => {
    const currentIndex = files.findIndex((f) => f.path === selectedFile);
    if (currentIndex < files.length - 1) {
      const nextFile = files[currentIndex + 1];
      if (nextFile) {
        handleSelectFile(nextFile.path);
      }
    }
  }, [files, selectedFile, handleSelectFile]);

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
      const existingComment = localComments.find(
        (c) => c.id === input.comment_id,
      );
      if (!existingComment) {
        return { success: false, error: "Comment not found" };
      }
      const updatedComment: ReviewComment = {
        ...existingComment,
        body: input.body,
        updatedAt: new Date().toISOString(),
      };
      return { success: true, comment: updatedComment };
    },
    [localComments],
  );

  const handleSubmitDeleteComment = useCallback(
    async (
      _input: DeleteReviewCommentInput,
    ): Promise<{ success: boolean; error?: string }> => {
      return { success: true };
    },
    [],
  );

  const fileComments = useMemo(
    () => localComments.filter((c) => c.filePath === selectedFile),
    [localComments, selectedFile],
  );

  const repoPath = `${owner.username}/${repoName}`;

  const mergeControls = canPerformMerge ? (
    <div className="flex items-center gap-1">
      <Button size="sm" onClick={handleMerge} disabled={isMergePending}>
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
                    <span className="text-muted-foreground text-xs">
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
        <RepoButtons repoPath={repoPath} />
      </>
    ),
    center: mergeControls,
    right: <AuthButtons user={user} />,
  });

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
          <span className="ml-auto text-muted-foreground text-xs">
            {commits.length} commit{commits.length !== 1 ? "s" : ""} &middot;{" "}
            {files.length} file{files.length !== 1 ? "s" : ""}
          </span>
        </div>
      </div>

      <div
        className="flex overflow-hidden rounded-lg border"
        style={{ height: "min(70vh, 700px)" }}
      >
        <aside className="w-64 shrink-0 border-r bg-muted/20">
          <PrFileBrowser
            files={files}
            selectedFile={selectedFile}
            onSelectFile={handleSelectFile}
          />
        </aside>
        <main className="flex min-w-0 flex-1 flex-col overflow-hidden">
          <div className="flex flex-1 flex-col overflow-hidden">
            {files.length === 0 ? (
              <div className="flex h-full flex-col items-center justify-center gap-2 text-muted-foreground">
                <p>No files to display</p>
                <p className="text-sm">
                  This pull request has no changed files or the diff could not
                  be loaded.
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
                user={user}
              />
            ) : (
              <div className="flex h-full items-center justify-center text-muted-foreground">
                Select a file to view its diff
              </div>
            )}
          </div>
        </main>
      </div>
    </div>
  );
}
