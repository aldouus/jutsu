"use client";

import {
  GitCommitIcon,
  GitMergeIcon,
  GitPullRequestClosedIcon,
  MessageSquareIcon,
  PencilIcon,
  PlusIcon,
  TrashIcon,
} from "lucide-react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import {
  useCallback,
  useEffect,
  useMemo,
  useRef,
  useState,
  useTransition,
} from "react";
import { useBottomBar } from "@/components/layout/bottom-bar/context";
import { FileTree } from "@/components/repo/file-tree";
import { Avatar, AvatarFallback, AvatarImage } from "@/components/ui/avatar";
import { Badge } from "@/components/ui/badge";
import { Button } from "@/components/ui/button";
import { Markdown } from "@/components/ui/markdown";
import {
  Popover,
  PopoverClose,
  PopoverPopup,
  PopoverTrigger,
} from "@/components/ui/popover";
import { ScrollArea } from "@/components/ui/scroll-area";
import { Separator } from "@/components/ui/separator";
import { Textarea } from "@/components/ui/textarea";
import { Toolbar, ToolbarButton, ToolbarGroup } from "@/components/ui/toolbar";
import type { ChangedFile, FileStatus } from "@/lib/types/change";
import type {
  CreatePullRequestCommentInput,
  DeletePullRequestCommentInput,
  PullRequest,
  PullRequestComment,
  PullRequestCommit,
  ReviewComment,
  UpdatePullRequestCommentInput,
} from "@/lib/types/pull-request";
import { cn, formatRelativeTime, getInitials } from "@/lib/utils";

interface PullRequestOverviewProps {
  owner: {
    username: string;
    avatarUrl?: string;
  };
  repoName: string;
  pullRequest: PullRequest;
  author: {
    id: string;
    username: string;
    avatarUrl?: string;
  };
  commits: PullRequestCommit[];
  comments: PullRequestComment[];
  reviewComments: ReviewComment[];
  user?: {
    id: string;
    username: string;
    avatarUrl?: string;
  } | null;
  onAddComment?: (comment: PullRequestComment) => void;
  onUpdateComment?: (comment: PullRequestComment) => void;
  onDeleteComment?: (commentId: string) => void;
  onSubmitComment?: (input: CreatePullRequestCommentInput) => Promise<{
    success: boolean;
    comment?: PullRequestComment;
    error?: string;
  }>;
  onSubmitEditComment?: (input: UpdatePullRequestCommentInput) => Promise<{
    success: boolean;
    comment?: PullRequestComment;
    error?: string;
  }>;
  onSubmitDeleteComment?: (
    input: DeletePullRequestCommentInput,
  ) => Promise<{ success: boolean; error?: string }>;
  files?: Array<{ path: string; status: "added" | "modified" | "deleted" }>;
  filesPath?: string | null;
}

type TimelineEvent =
  | { type: "opened"; timestamp: string }
  | { type: "comment"; data: PullRequestComment; timestamp: string }
  | { type: "review_comment"; data: ReviewComment; timestamp: string }
  | { type: "commit"; data: PullRequestCommit; timestamp: string }
  | { type: "merged"; timestamp: string; mergedBy?: string }
  | { type: "closed"; timestamp: string };

export function PullRequestOverview({
  owner,
  repoName,
  pullRequest,
  author,
  commits,
  comments,
  reviewComments,
  user,
  onAddComment,
  onUpdateComment,
  onDeleteComment,
  onSubmitComment,
  onSubmitEditComment,
  onSubmitDeleteComment,
  files,
  filesPath,
}: PullRequestOverviewProps) {
  const { setPanelContent } = useBottomBar();
  const textareaRef = useRef<HTMLTextAreaElement>(null);
  const router = useRouter();

  const [isComposing, setIsComposing] = useState(false);
  const [editingComment, setEditingComment] =
    useState<PullRequestComment | null>(null);
  const [commentBody, setCommentBody] = useState("");
  const [editBody, setEditBody] = useState("");
  const [isSubmitting, startTransition] = useTransition();

  const timeline = buildTimeline(
    pullRequest,
    commits,
    comments,
    reviewComments,
  );

  const handleOpenCommentForm = useCallback(() => {
    setIsComposing(true);
    setCommentBody("");
  }, []);

  const handleCloseCommentForm = useCallback(() => {
    setIsComposing(false);
    setCommentBody("");
  }, []);

  const handleSubmitComment = useCallback(() => {
    if (!commentBody.trim() || !onSubmitComment) return;

    startTransition(async () => {
      const result = await onSubmitComment({
        pull_request_id: pullRequest.id,
        body: commentBody,
      });

      if (result.success && result.comment) {
        onAddComment?.(result.comment);
        setIsComposing(false);
        setCommentBody("");
      }
    });
  }, [commentBody, onSubmitComment, onAddComment, pullRequest.id]);

  const handleStartEdit = useCallback((comment: PullRequestComment) => {
    setEditingComment(comment);
    setEditBody(comment.body);
  }, []);

  const handleCancelEdit = useCallback(() => {
    setEditingComment(null);
    setEditBody("");
  }, []);

  const handleSubmitEdit = useCallback(
    (commentId: string) => {
      if (!editBody.trim() || !onSubmitEditComment) return;

      startTransition(async () => {
        const result = await onSubmitEditComment({
          comment_id: commentId,
          body: editBody,
        });

        if (result.success && result.comment) {
          onUpdateComment?.(result.comment);
          setEditingComment(null);
          setEditBody("");
        }
      });
    },
    [editBody, onSubmitEditComment, onUpdateComment],
  );

  const handleDeleteComment = useCallback(
    (commentId: string) => {
      if (!onSubmitDeleteComment) return;

      startTransition(async () => {
        const result = await onSubmitDeleteComment({
          comment_id: commentId,
        });

        if (result.success) {
          onDeleteComment?.(commentId);
        }
      });
    },
    [onSubmitDeleteComment, onDeleteComment],
  );

  useEffect(() => {
    if (isComposing) {
      setPanelContent(
        <CommentPanel
          mode="create"
          value={commentBody}
          onChange={setCommentBody}
          onSubmit={handleSubmitComment}
          onClose={handleCloseCommentForm}
          isSubmitting={isSubmitting}
          textareaRef={textareaRef}
        />,
      );
    } else if (editingComment) {
      setPanelContent(
        <CommentPanel
          mode="edit"
          comment={editingComment}
          value={editBody}
          onChange={setEditBody}
          onSubmit={() => handleSubmitEdit(editingComment.id)}
          onClose={handleCancelEdit}
          isSubmitting={isSubmitting}
          textareaRef={textareaRef}
        />,
      );
    } else {
      setPanelContent(null);
    }

    return () => {
      setPanelContent(null);
    };
  }, [
    isComposing,
    editingComment,
    commentBody,
    editBody,
    handleSubmitComment,
    handleSubmitEdit,
    handleCloseCommentForm,
    handleCancelEdit,
    isSubmitting,
    setPanelContent,
  ]);

  useEffect(() => {
    if (isComposing || editingComment) {
      textareaRef.current?.focus();
    }
  }, [isComposing, editingComment]);

  const treeFiles = useMemo(
    () => (files ?? []).map((f) => ({ id: f.path, path: f.path })),
    [files],
  );

  const fileStatuses = useMemo(
    () =>
      new Map<string, FileStatus>((files ?? []).map((f) => [f.path, f.status])),
    [files],
  );

  const handleFileSelect = useCallback(
    (path: string) => {
      const basePath = `/${owner.username}/${repoName}/pulls/${pullRequest.number}/files`;
      router.push(`${basePath}/${path}`);
    },
    [owner.username, repoName, pullRequest.number, router],
  );

  return (
    <div className="mx-auto max-w-[1400px] px-6 py-8">
      <header className="mb-4">
        <h1 className="mb-2 font-semibold text-2xl">{pullRequest.title}</h1>
        <div className="flex flex-wrap items-center gap-2 text-muted-foreground text-sm">
          <StatusBadge status={pullRequest.status} />
          <span>
            <Link
              href={`/${author.username}`}
              className="font-medium text-foreground hover:underline"
            >
              {author.username}
            </Link>{" "}
            wants to merge{" "}
            <span className="font-mono text-primary">
              {pullRequest.sourceBookmarkName}
            </span>{" "}
            into{" "}
            <span className="font-mono text-primary">
              {pullRequest.targetBookmarkName}
            </span>
          </span>
        </div>
      </header>

      <div
        className="flex overflow-hidden rounded-lg border"
        style={{ height: "min(70vh, 700px)" }}
      >
        {treeFiles.length > 0 && (
          <aside className="flex w-64 shrink-0 flex-col border-r bg-muted/20">
            <ScrollArea className="min-h-0 flex-1">
              <FileTree
                files={treeFiles}
                owner={owner.username}
                repo={repoName}
                onFileSelect={(path) => handleFileSelect(path)}
                fileStatuses={fileStatuses}
              />
            </ScrollArea>
          </aside>
        )}
        <main className="flex min-w-0 flex-1 flex-col overflow-hidden">
          <ScrollArea orientation="vertical" className="flex-1">
            <div className="mx-auto max-w-3xl p-6">
              <div className="space-y-4">
                <DescriptionCard
                  author={author}
                  description={pullRequest.description}
                  insertedAt={pullRequest.insertedAt}
                />

                <Separator />

                <div className="relative space-y-0 pl-6">
                  <div className="-translate-x-1/2 absolute top-0 bottom-0 left-3 w-px bg-border" />

                  {timeline.map((event, index) => (
                    <TimelineItem
                      key={`${event.type}-${index}`}
                      event={event}
                      user={user}
                      owner={owner}
                      repoName={repoName}
                      pullRequestNumber={pullRequest.number}
                      isEditing={
                        event.type === "comment" &&
                        editingComment?.id === event.data.id
                      }
                      onStartEdit={handleStartEdit}
                      onDelete={handleDeleteComment}
                      isSubmitting={isSubmitting}
                    />
                  ))}
                </div>

                {user && pullRequest.status === "open" && (
                  <>
                    <Separator />
                    <div className="flex items-center gap-3">
                      <Avatar className="size-8 shrink-0">
                        <AvatarFallback>
                          {getInitials(user.username)}
                        </AvatarFallback>
                        <AvatarImage src={user.avatarUrl} />
                      </Avatar>
                      <Button
                        variant="outline"
                        className="flex-1 justify-start text-muted-foreground"
                        onClick={handleOpenCommentForm}
                        disabled={isComposing || !!editingComment}
                      >
                        <PlusIcon className="size-4" />
                        Leave a comment...
                      </Button>
                    </div>
                  </>
                )}
              </div>
            </div>
          </ScrollArea>
        </main>
      </div>
    </div>
  );
}

function buildTimeline(
  pullRequest: PullRequest,
  commits: PullRequestCommit[],
  comments: PullRequestComment[],
  reviewComments: ReviewComment[],
): TimelineEvent[] {
  const events: TimelineEvent[] = [];

  events.push({ type: "opened", timestamp: pullRequest.insertedAt });

  for (const commit of commits) {
    events.push({
      type: "commit",
      data: commit,
      timestamp: commit.authoredAt,
    });
  }

  for (const comment of comments) {
    events.push({
      type: "comment",
      data: comment,
      timestamp: comment.insertedAt,
    });
  }

  for (const reviewComment of reviewComments) {
    events.push({
      type: "review_comment",
      data: reviewComment,
      timestamp: reviewComment.insertedAt,
    });
  }

  if (pullRequest.status === "merged" && pullRequest.mergedAt) {
    events.push({
      type: "merged",
      timestamp: pullRequest.mergedAt,
      mergedBy: pullRequest.mergedBy,
    });
  }

  if (pullRequest.status === "closed" && pullRequest.closedAt) {
    events.push({
      type: "closed",
      timestamp: pullRequest.closedAt,
    });
  }

  events.sort(
    (a, b) => new Date(a.timestamp).getTime() - new Date(b.timestamp).getTime(),
  );

  return events;
}

interface CommentPanelProps {
  mode: "create" | "edit";
  comment?: PullRequestComment;
  value: string;
  onChange: (value: string) => void;
  onSubmit: () => void;
  onClose: () => void;
  isSubmitting: boolean;
  textareaRef: React.RefObject<HTMLTextAreaElement | null>;
}

function CommentPanel({
  mode,
  comment,
  value,
  onChange,
  onSubmit,
  onClose,
  isSubmitting,
  textareaRef,
}: CommentPanelProps) {
  const isEdit = mode === "edit";

  return (
    <div className="flex flex-col gap-2 p-3">
      <Textarea
        ref={textareaRef}
        className="min-h-20 rounded-xl"
        placeholder={isEdit ? "Edit your comment..." : "Write a comment..."}
        value={value}
        onChange={(e) => onChange(e.target.value)}
        disabled={isSubmitting}
      />
      <Toolbar className="justify-between pl-3">
        <div className="flex items-center gap-2 text-muted-foreground text-xs">
          {isEdit && comment && (
            <>
              <span className="font-medium text-foreground">
                {comment.author?.username}
              </span>
              <span>Editing comment</span>
            </>
          )}
          {!isEdit && <span>New comment</span>}
        </div>
        <ToolbarGroup>
          <ToolbarButton
            render={
              <Button
                variant="ghost"
                size="sm"
                onClick={onClose}
                disabled={isSubmitting}
              >
                Cancel
              </Button>
            }
          />
          <ToolbarButton
            render={
              <Button
                size="sm"
                onClick={onSubmit}
                disabled={!value.trim() || isSubmitting}
              >
                {isSubmitting
                  ? isEdit
                    ? "Saving..."
                    : "Posting..."
                  : isEdit
                    ? "Save"
                    : "Comment"}
              </Button>
            }
          />
        </ToolbarGroup>
      </Toolbar>
    </div>
  );
}

interface DescriptionCardProps {
  author: {
    id: string;
    username: string;
    avatarUrl?: string;
  };
  description?: string;
  insertedAt: string;
}

function DescriptionCard({
  author,
  description,
  insertedAt,
}: DescriptionCardProps) {
  return (
    <div className="rounded-lg border bg-card">
      <div className="flex items-center gap-2 border-b bg-muted/30 px-4 py-2">
        <Avatar className="size-6">
          <AvatarFallback>{getInitials(author.username)}</AvatarFallback>
          <AvatarImage src={author.avatarUrl} />
        </Avatar>
        <Link
          href={`/${author.username}`}
          className="font-medium text-sm hover:underline"
        >
          {author.username}
        </Link>
        <span className="text-muted-foreground text-xs">
          opened {formatRelativeTime(insertedAt)}
        </span>
      </div>
      <div className="p-4">
        {description ? (
          <Markdown className="text-sm">{description}</Markdown>
        ) : (
          <p className="text-muted-foreground text-sm italic">
            No description provided.
          </p>
        )}
      </div>
    </div>
  );
}

interface TimelineItemProps {
  event: TimelineEvent;
  user?: { id: string; username: string; avatarUrl?: string } | null;
  owner: { username: string; avatarUrl?: string };
  repoName: string;
  pullRequestNumber?: number;
  isEditing: boolean;
  onStartEdit: (comment: PullRequestComment) => void;
  onDelete: (commentId: string) => void;
  isSubmitting: boolean;
}

function TimelineItem({
  event,
  user,
  owner,
  repoName,
  pullRequestNumber,
  isEditing,
  onStartEdit,
  onDelete,
  isSubmitting,
}: TimelineItemProps) {
  switch (event.type) {
    case "opened":
      return null;

    case "commit":
      return (
        <div className="relative flex items-start gap-3 py-2">
          <div className="-translate-x-1/2 absolute left-0 flex size-6 items-center justify-center rounded-full bg-muted">
            <GitCommitIcon className="size-3 text-muted-foreground" />
          </div>
          <div className="flex-1 pl-4">
            <div className="flex items-center gap-2 text-sm">
              <span className="font-medium">{event.data.authorName}</span>
              <span className="text-muted-foreground">added a commit</span>
              <code className="rounded bg-muted px-1.5 py-0.5 font-mono text-xs">
                {event.data.sha.slice(0, 7)}
              </code>
              <span className="text-muted-foreground text-xs">
                {formatRelativeTime(event.timestamp)}
              </span>
            </div>
            <p className="mt-1 text-muted-foreground text-sm">
              {event.data.message}
            </p>
          </div>
        </div>
      );

    case "comment":
      return (
        <CommentItem
          comment={event.data}
          user={user}
          isEditing={isEditing}
          onStartEdit={() => onStartEdit(event.data)}
          onDelete={() => onDelete(event.data.id)}
          isSubmitting={isSubmitting}
        />
      );

    case "review_comment": {
      const lineRef =
        event.data.startLine === event.data.endLine
          ? `L${event.data.startLine}`
          : `L${event.data.startLine}-L${event.data.endLine}`;
      return (
        <div className="relative flex items-start gap-3 py-2">
          <div className="-translate-x-1/2 absolute left-0 flex size-6 items-center justify-center rounded-full bg-muted">
            <MessageSquareIcon className="size-3 text-muted-foreground" />
          </div>
          <div className="flex-1 pl-4">
            <div className="flex items-center gap-2 text-sm">
              <Avatar className="size-5">
                <AvatarFallback>
                  {getInitials(event.data.author?.username)}
                </AvatarFallback>
                <AvatarImage src={event.data.author?.avatarUrl} />
              </Avatar>
              <Link
                href={`/${event.data.author?.username}`}
                className="font-medium hover:underline"
              >
                {event.data.author?.username ?? "Unknown"}
              </Link>
              <span className="text-muted-foreground">
                commented on{" "}
                <Link
                  href={`/${owner.username}/${repoName}/pulls/${pullRequestNumber}?file=${encodeURIComponent(event.data.filePath)}#${lineRef}`}
                  className="font-mono text-primary hover:underline"
                >
                  {event.data.filePath}:{lineRef}
                </Link>
              </span>
              <span className="text-muted-foreground text-xs">
                {formatRelativeTime(event.timestamp)}
              </span>
            </div>
            <div className="mt-2 rounded-lg border bg-card p-3">
              <Markdown className="text-sm">{event.data.body}</Markdown>
            </div>
          </div>
        </div>
      );
    }

    case "merged":
      return (
        <div className="relative flex items-start gap-3 py-2">
          <div className="-translate-x-1/2 absolute left-0 flex size-6 items-center justify-center rounded-full bg-purple-500/20">
            <GitMergeIcon className="size-3 text-purple-500" />
          </div>
          <div className="flex-1 pl-4">
            <div className="flex items-center gap-2 text-sm">
              <span className="font-medium text-purple-500">
                Pull request merged
              </span>
              <span className="text-muted-foreground text-xs">
                {formatRelativeTime(event.timestamp)}
              </span>
            </div>
          </div>
        </div>
      );

    case "closed":
      return (
        <div className="relative flex items-start gap-3 py-2">
          <div className="-translate-x-1/2 absolute left-0 flex size-6 items-center justify-center rounded-full bg-muted">
            <GitPullRequestClosedIcon className="size-3 text-muted-foreground" />
          </div>
          <div className="flex-1 pl-4">
            <div className="flex items-center gap-2 text-sm">
              <span className="font-medium text-muted-foreground">
                Pull request closed
              </span>
              <span className="text-muted-foreground text-xs">
                {formatRelativeTime(event.timestamp)}
              </span>
            </div>
          </div>
        </div>
      );
  }
}

interface CommentItemProps {
  comment: PullRequestComment;
  user?: { id: string; username: string; avatarUrl?: string } | null;
  isEditing: boolean;
  onStartEdit: () => void;
  onDelete: () => void;
  isSubmitting: boolean;
}

function CommentItem({
  comment,
  user,
  isEditing,
  onStartEdit,
  onDelete,
  isSubmitting,
}: CommentItemProps) {
  const isAuthor = user?.id === comment.authorId;

  return (
    <div className="relative py-2">
      <div className="-translate-x-1/2 absolute top-4 left-0 flex size-6 items-center justify-center rounded-full bg-muted">
        <MessageSquareIcon className="size-3 text-muted-foreground" />
      </div>
      <div
        className={cn(
          "ml-4 rounded-lg border bg-card",
          isEditing && "border-orange-500 ring-1 ring-orange-500/20",
        )}
      >
        <div className="flex items-center justify-between border-b bg-muted/30 px-4 py-2">
          <div className="flex items-center gap-2">
            <Avatar className="size-5">
              <AvatarFallback>
                {getInitials(comment.author?.username)}
              </AvatarFallback>
              <AvatarImage src={comment.author?.avatarUrl} />
            </Avatar>
            <Link
              href={`/${comment.author?.username}`}
              className="font-medium text-sm hover:underline"
            >
              {comment.author?.username ?? "Unknown"}
            </Link>
            <span className="text-muted-foreground text-xs">
              {formatRelativeTime(comment.insertedAt)}
            </span>
            {comment.updatedAt !== comment.insertedAt && (
              <span className="text-muted-foreground text-xs">(edited)</span>
            )}
            {isEditing && <Badge variant="warning">Editing</Badge>}
          </div>
          {isAuthor && !isEditing && (
            <div className="flex gap-1">
              <Button
                variant="ghost"
                size="icon-xs"
                onClick={onStartEdit}
                disabled={isSubmitting}
                title="Edit comment"
              >
                <PencilIcon />
              </Button>
              <Popover>
                <PopoverTrigger
                  render={
                    <Button
                      variant="ghost"
                      size="icon-xs"
                      disabled={isSubmitting}
                      title="Delete comment"
                    />
                  }
                >
                  <TrashIcon />
                </PopoverTrigger>
                <PopoverPopup
                  tooltipStyle
                  side="inline-start"
                  align="center"
                  className="rounded-xl"
                  style={{ padding: 0 }}
                >
                  <Toolbar className="gap-1 border-none p-1">
                    <PopoverClose
                      render={
                        <Button variant="ghost" size="sm">
                          Cancel
                        </Button>
                      }
                    />
                    <PopoverClose
                      render={
                        <Button
                          variant="destructive"
                          size="sm"
                          onClick={onDelete}
                        >
                          Delete
                        </Button>
                      }
                    />
                  </Toolbar>
                </PopoverPopup>
              </Popover>
            </div>
          )}
        </div>
        <div className="p-4">
          <Markdown className="text-sm">{comment.body}</Markdown>
        </div>
      </div>
    </div>
  );
}

function StatusBadge({ status }: { status: PullRequest["status"] }) {
  const variants = {
    open: "bg-success/20 text-success",
    closed: "bg-muted text-muted-foreground",
    merged: "bg-purple-500/20 text-purple-500",
  };

  return (
    <span
      className={cn(
        "rounded-full px-2 py-0.5 font-medium text-xs capitalize",
        variants[status],
      )}
    >
      {status}
    </span>
  );
}
